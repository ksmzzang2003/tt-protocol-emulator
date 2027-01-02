# Chronos-7 Verification Methodology & Evidence (7-Layer Defense-in-Depth)

> **Core Principle:** No single simulator, formal solver, or AI-generated claim is trusted in isolation. Every layer below is backed by an **independent, deterministic checker** and a committed machine-readable artifact in [`docs/results/`](results/). All **17/17** silicon source and signoff files are pinned by SHA-256 in [`docs/results/hardware_freeze.sha256`](results/hardware_freeze.sha256).

![7-Layer Verification Pyramid & Feedback-Loop Acceleration](figures/verification_pyramid.svg)

## At a Glance: The 7 Verification Layers

| Layer | Engine / Tool | What It Proves | Live Measured Result | Artifact / Command |
| :---: | :--- | :--- | :--- | :--- |
| **L1** | Verilator RTL + Rust SSOT + Apple `tcpdump` | Functional correctness, real-rate wire framing, CRC, lossless asm round-trip | **`1,000,000`** lockstep (`0` err) · **`28/28`** zero-stub flagships (`789w`, max `82/256w`) · **`4,096/4,096`** random asm RT · **UDP+ICMP `tcpdump` OK** | [`tta_flagships.json`](results/tta_flagships.json) · `tta_verify` |
| **L2** | `chronos_simd64` (u64 SWAR) + `chronos_splice` DAG | Ultra-fast mutation coverage & incremental regression loop | **`20.38 Gcyc/s` (`228,237×` vs 5L `iverilog`)** · **`2,560/2,560` mutants in `36.6 µs`** · **`0.576 ms` warm DAG (`4,246×`)** | [`simd64_speedup_bench.json`](results/simd64_speedup_bench.json) · [`splice_bench.json`](results/splice_bench.json) |
| **L3** | SymbiYosys (`rIC3` + `bitwuzla`), EQY, Atlas, CDC | Unbounded safety invariants, ISA↔RTL equivalence, Meta-Lane isolation, CDC | **`16/16` SBY (`42/42` tasks)** · **`8/8` EQY** · **`689,152`-check 4-state Atlas (`0` err)** · **CDC PASS (`3,654` DFFs, `0` latches, 2-FF all 16 pads)** | [`formal/sby/`](../formal/sby/) · [`atlas_proof_report.json`](results/atlas_proof_report.json) · [`cdc_report.txt`](results/cdc_report.txt) |
| **L4** | Lean 4.38 + **`pluplu-clang`** & **`aitp`** | Independent pure-kernel machine proofs of ISA, CRC, Meta-Lane, & RTL traces | **`76` pure-kernel theorems (`33` `ChronosMin` + `43` `ChronosExec` / `16,617` RTL cyc + decoders)** · **`0` forbidden axioms** | [`chronos7_lean.json`](results/chronos7_lean.json) · `check_lean.sh` |
| **L5** | LibreLane 5M + KLayout + Netgen + Verilator GL + TT CI | Full physical signoff, freeze integrity, & post-PnR gate-level execution | **`75.48/119.96/181.41 MHz`** (`0` vios @ `13.5 ns`) · **0 DRC/Ant/LVS/Precheck (`16m 17s`)** · **`9/9` GL (`44,551` cyc, `0.473 s`)** · **Cloud `gds` ✅** | [`chronos_min_signoff.json`](results/chronos_min_signoff.json) · [`gl_suite_report.json`](results/gl_suite_report.json) |
| **L6** | OpenSTA 3.1.0 + `iverilog -gspecify` + Analog Stress | Physical silicon corners, OCV/jitter/load/MTBF, SDF delays, noisy wires | **6-corner PVT (`±10%` OCV, `3.5 ns` jitter, `MTBF>10¹³ yr`)** · **4-corner SDF (`1,430/890/580 ps`)** · **`7/7+3/3` analog (`1.23M` GL cyc)** | [`silicon_physics_verification.md`](silicon_physics_verification.md) · [`phys_channel_report.json`](results/phys_channel_report.json) |
| **L7** | Post-Freeze Synth + `drand` + Zero-Tool Agents | True generalization to protocols unseen at freeze time | **`64/64` blind synth** · **`drand #6778070` `16/16` novel** · **20-run zero-tool Try-1 (`pro 10/10`, `flash 8/10`, Phase B `8/8`)** | [`blind_challenge.md`](blind_challenge.md) · [`blind_agent_trial.md`](blind_agent_trial.md) |

One-command parallel verification across all fast gates (~`8.6 s` warm):

```bash
./scripts/check_hardware_freeze.sh && ./scripts/verify_fast.sh
```

---

## Layer 1 — SSOT RTL Lockstep & Full-Fidelity Protocol Semantics

- **Single Source of Truth (`crates/chronos_tta`):** One Rust definition owns the uniform 32-bit TTA instruction encoding, lossless text assembler/disassembler, and golden cycle model (`PIPE_IR=1`).
- **Assembler round-trip:** `4,096 / 4,096` random 32-bit words satisfy `assemble(disassemble(w)) == w`.
- **1,000,000-cycle differential lockstep:** Verilated `chronos_tta_lane.sv` matches the Rust golden model for `1,000,000 / 1,000,000` cycles with **`0` mismatches**.
- **28/28 semantic flagships (`0` edge-only stubs):** Every program in [`firmware_tta/`](../firmware_tta/) is decoded by a full protocol receiver, CRC checker, or open-drain monitor (`789` words total, avg `28.2w`, max `82/256w`). See [`protocol_portfolio.md`](protocol_portfolio.md).
- **Concurrent 3-protocol execution:** `concurrent_3proto_demo` steps UART (`"C7!"`), SPI (`0xA5/0x3C`), and open-drain I²C (`0x42 → 0x9B`) simultaneously on 3 lanes (`334` cycles with all three mid-frame) — every wire decoded exact, zero hardware changes.
- **External packet decoder:** Apple's native `/usr/sbin/tcpdump` parses raw 10 Mbps Manchester `.pcap` captures for both **UDP (`FCS=0x19C7F82F`)** and **ICMP (`FCS=0xF5919C2F`)** with zero bad checksums.

---

## Layer 2 — Ultra-Fast Verification Loop (`chronos_simd64` + `chronos_splice`)

Slow checkers get skipped; fast checkers run on every edit.

- **64-way bit-sliced `u64` SWAR (`crates/chronos_simd64`):** Evaluates 64 parallel lane instances per word (`640` concurrent lanes across 10 threads). Verified against `TtaLane` over `640,000` lane-cycles (`0` mismatches).
  - **Dynamic SWAR:** `14.75 Gcyc/s` (`165,192×` vs. 5-lane `iverilog` chip baseline at `89.3 kcyc/s`).
  - **Compiled SWAR:** **`20.38 Gcyc/s`** (**`228,237×`** vs. 5-lane `iverilog` chip; `45,646×` vs. 5L-lane; `24,798×` vs. 1L).
  - **Exhaustive SWAR mutation sweep:** **`2,560 / 2,560` mutants killed in `0.0366 ms` (`36.6 µs`)** — replacing slow overnight mutation campaigns.
- **Blood-inspired Typed-Effect Incremental DAG (`crates/chronos_splice`):** Tracks fine-grained typed effects (`Lint`, `SbyProof`, `SimdCheck`, `VerilatorFlagship`, `LeanCheck`).
  - Cold full run (`5/5` nodes): `2,445.56 ms`
  - Warm no-op (`0/5` nodes): **`0.576 ms`** (**`4,246×`** faster)
  - 1-firmware edit: `224.2 ms` · 1-Lean edit (`pluplu-clang`): `209.0 ms`
- **Parallel wave runner (`scripts/verify_fast.sh`):** Executes all 16 local verification gates concurrently in **`~8.6 s`** warm (~`4.1×` effective parallelism).

---

## Layer 3 — Formal Hardware Verification, EQY, Atlas & CDC

- **SymbiYosys (`16/16` suites, `42/42` tasks):** Bounded (`bitwuzla`) and unbounded k-induction (`rIC3`) proofs in [`formal/sby/`](../formal/sby/), including:
  - `tta_isa_miter`: formal symbolic equivalence between the 32-bit TTA specification and `chronos_tta_lane.sv`.
  - `tta_lane_safe`: open-drain clamp `(od_mask & pin_out & pin_oe) == 0`, trap Hi-Z force, and `PC` bounds.
  - `meta_dma_iso`: proves autonomous Meta-Lane DMA (`XBAR dst = 5, 6, 7`) **cannot** write a running lane's SRAM and **always** yields to Host SPI.
  - `chip_top_formal`: full-chip top-level safety and pin-reclaim isolation (`CS_N` clamped high when `pin_reclaim=1`).
- **Equivalence Checking (`8/8` EQY):** Gate/RTL submodule equivalence in `18.40 s`.
- **Exhaustive 4-State Mealy Atlas (`689,152` checks, `15.6 ms`, `0` errors):** Verifies every reachable transition of the 4-state `LUT16` line coder (NRZ, NRZI, MLT-3, Bipolar AMI, Maj3 deglitch).
- **Structural CDC & Reset Audit (`scripts/cdc_check.py` → [`cdc_report.txt`](results/cdc_report.txt)):** **PASS** — 1 clock (`clk`), 1 async reset (`rst_n`), `3,654` DFFs, `0` latches, `3,659/3,659` `.CLK/.A_CLK` pins on `459` CTS nets, and **full 2-FF synchronizers on ALL 16 external protocol pads** (`ui_in[7:0]`, `uio_in[7:0]`) plus 2-FF/3-FF Host SPI sync.

---

## Layer 4 — Pure-Kernel Dual-Kernel Lean 4 Proofs (`76` Theorems)

All formal Lean 4 theorems are checked independently by **two non-Lean kernels** — `pluplu-clang` and `aitp` — with explicit `#print axioms` audits forbidding `sorryAx`, `Lean.ofReduceBool`, and `Lean.trustCompiler`:

- **`formal/lean/ChronosMin.lean` (`33` theorems, `0` imports, `68,728` decls):** Bit-exact CRC32 MSB+reflected equivalence, open-drain safety, 1-format TTA word layout, Meta-Lane isolation invariants, and flagship SRAM fit proofs (`flagship28_count_eq_28`, `flagship28_total_words = 789`, `flagship28_max_le_82`). Checked in `266.6 ms` (`pluplu-clang`) + `568.8 ms` (`aitp`).
- **`formal/lean/ChronosExec/` (`43` theorems, `70,855+` decls):** Cycle-exact pure-kernel replay of all **28 Verilated RTL flagship sessions (`16,617` cycles)**, global invariants (`openDrainSafe_all_28`, `trapFree_all_28`), and wire/frame decoders (`uart_tx` `"ChronosTTA"`, `spi_master_m0` `0xA5`, WS2812B/DShot600 pulses, RX/CRC outputs). Checked in `484.6 ms` (`pluplu-clang`).

---

## Layer 5 — Physical Signoff, Freeze Integrity & Post-PnR Gate-Level Sim

- **5-Metal LibreLane Signoff (`16m 17s`, `CLOCK_PERIOD = 13.5 ns`):**
  - **Area:** `28,210` stdcells (`−22.7%` vs Chronos-6), `3,654` DFFs, `5` `RM_IHPSG13_1P_256x32_c2_bm_bist` macros, `190` antenna diodes, `56.35%` core util (`45.10%` stdcell), `1.677 m` wirelength, `201,236` vias.
  - **Timing:** Post-RCX **`75.48 / 119.96 / 181.41 MHz`** (SS / TT / FF), `0` setup/hold violations, `+15.48 MHz` SS margin above `60 MHz` nominal.
  - **Gates:** `0` DRT DRC · `0` KLayout DRC (`160.29 s`) · `0/0` Antenna · **Netgen LVS `28,219 == 28,219` devs / `28,200 == 28,200` nets** · Official Tiny Tapeout Precheck **PASS**.
- **Cryptographic Hardware Freeze:** [`scripts/check_hardware_freeze.sh`](../scripts/check_hardware_freeze.sh) verifies all **17/17** silicon files in [`docs/results/hardware_freeze.sha256`](results/hardware_freeze.sha256).
- **Post-PnR Gate-Level Suite (`9/9` PASS):** Native ARM64 Verilator runs `44,551` cycles on the frozen `28,210`-cell netlist `tt_submission/tt_um_chronos.v` (committed snapshot `0.473 s` / `94.16 kcyc/s`), including **GL Test 7** (live single-lane hot-swap, `0c` peer jitter) and **GL Test 9** (Zero-Host Autonomous Meta-Lane DMA, `CS_N = 1`, `T=12c → 20c`, `0c` peer jitter).
- **Tiny Tapeout Cloud CI:** Green `gds` (`650c82b`, identical 17/17 frozen silicon), `test` (cocotb RTL `0.78 s` + GL `16.43 s`), `docs` PDF, and `site` Pages.

---

## Layer 6 — `$0` Silicon-Physics Virtual Lab

Because physical tapeout/FPGA bring-up costs hundreds of dollars, we built an extreme-rigor `$0` virtual lab using foundry Liberty/SPEF/SDF models and continuous-time analog channel physics. Full details: [`silicon_physics_verification.md`](silicon_physics_verification.md).

![$0 Silicon-Physics Virtual Lab Dashboard](figures/silicon_physics_dashboard.svg)

- **OpenSTA 3.1.0 (`silicon_pvt_physics.json`):** 6-corner PVT (`75.48 / 119.96 / 181.42 MHz` exact `1.2 V` + `117.35 / 178.98 / 248.55 MHz` `1.5 V` stdcell logic headroom), OCV thermal gradient (`±10%` PASS, `±15%` hold limit), jitter/droop (`3.50 ns` PASS, `4.00 ns` FAIL), PCB load (`0.006–2.0 pF` SS core PASS), and real 2-FF sync metastability (`t_res = 10.79 ns` SS → `log10(MTBF_yr) = 13.16..104.29`).
- **4-Corner `IOPATH` SDF (`sdf_3corner_report.json`):** `iverilog 13.0 -gspecify` passes `slow_60mhz`, `typ_60mhz`, `fast_60mhz`, and `slow_74p1mhz` (`0` SDF errors, `0` X-glitches, `0` OD violations; `t_co = 1,430.0 > 890.0 > 580.0 ps` rise, `1,420.0 > 890.0 > 580.0 ps` fall).
- **Continuous-Time Analog Stress (`phys_channel_report.json`):** **`7/7` physics tests + `3/3` negative controls PASS** across **`1,232,458`** post-PnR GL cycles (`8.87 s`), including `±2%` UART RX drift, 3 RC-corner open-drain I²C + `120c` clock stretch, `16/16` jitter/metastability phases, `256/256` EMI spikes rejected by `Maj3`, 100 m Cat5 UDP+ICMP decoded by Apple `/usr/sbin/tcpdump`, `300,000`-cycle 5-lane soak (`0` errors/contention), and `16/16` async brownout resets + `trap(0xE2)` Hi-Z.

---

## Layer 7 — Post-Freeze Blind Flexibility Proofs

![Zero-Tool Blind Coding-Agent Flexibility Ablation](figures/blind_agent_ablation.svg)

1. **64-Seed Blind Unknown-Protocol Synth ([`tta_synth_report.json`](results/tta_synth_report.json)):** `64/64` PASS (`32` clean + `32` `±1c` jittered, `period <= 1c`, `trap(0xE2)` verified).
2. **Live `drand` Post-Freeze Blind Challenge ([`blind_challenge.md`](blind_challenge.md)):** Round `#6778070` (`2027-01-01T03:12:00Z`, strictly post-freeze) generated **`16/16` novel protocols** (`8/8` clean + `8/8` `±1c` jittered, `0.064 s`) + `5/5` regression spot-checks PASS.
3. **20-Run Zero-Tool Try-1 Blind Coding-Agent Ablation ([`blind_agent_trial.md`](blind_agent_trial.md)):** Isolated coding agents with **`tool_calls = 0`** across all 20 audited transcripts, zero repo reads, and zero simulator retries wrote **10 never-before-seen real-world wire protocols** executed verbatim on both Verilated RTL and the frozen `28,210`-cell post-PnR netlist:
   - **Phase A (baseline manual, 6 TX + OD):** `pro 6/6` (100%), `flash 4/6` (66.7%; both misses = `shl` by `r1` assumption).
   - **Phase B (3 general doc clarifications, 4 harder HW-CRC / BMC RX / SSI RX / Full-Duplex 3-wire):** **`pro 4/4` (100%), `flash 4/4` (100%)** (`+33.3 pp` lift; `flash` beat `pro` on compactness: `18–38w` vs. `37–253w`!).
   - **Grand Total:** **`20/20` ASM + round-trip · `18/20` RTL & Post-PnR GL · `20/20` RTL↔GL parity**.

---

## Honest Proof Boundaries

| Claim | Proven Here? | Disclosure |
| :--- | :---: | :--- |
| Cycle-exact RTL ↔ golden ↔ post-PnR GL ↔ Lean replay | **Yes** | `1M` lockstep + `9/9` GL + `43` `ChronosExec` replay thms (`16,617` cyc) |
| Physical timing, DRC, Antenna, LVS, Precheck, PVT/OCV/MTBF | **Yes** | Foundry Liberty/SPEF/SDF + OpenROAD/KLayout/Netgen/TT CI |
| `iverilog` SDF full-chip `INTERCONNECT` & SRAM `CELL` arcs | **No (partial)** | `65,271` `INTERCONNECT` lines & `5` SRAM blocks omitted in `vvp`; covered by `OpenSTA 3.1.0` on `tt_um_chronos.nom.spef` |
| Physical FPGA / RP2350 / external third-party PCB bench capture | **No** | `$0` budget: ECP5 synthesis clean (`7,596 LUT4`, `0` prob), real-wire analog physics tested in simulation, not on a physical board |
| Sub-cycle (`< 16.7 ns` @ `60 MHz`) edge placement | **No** | Integer-cycle edges only (see [`physical_limits.md`](physical_limits.md)) |
| Human-authored (non-AI) blind firmware trial | **No** | 20-run zero-tool trial used two isolated Gemini model tiers (`gemini-helium-tiered-xhigh`, `gemini-4-hydrogen-tiered-high`), audited `tool_calls = 0` |
