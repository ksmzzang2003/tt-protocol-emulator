# Chronos-7 (`tt_um_chronos`) — Technical Writeup

**Tiny Tapeout × Jane Street Protocol Emulator ASIC Competition**  
**Process:** IHP 130 nm CMOS5L (`ihp-sg13cmos5l`, 5-metal stack; routing `Metal2–Metal4`)  
**Allocation:** `8×4` Tiny Tapeout tiles (`1,724.16 × 710.64 µm`, `1.225 mm²`)  
**Branch:** `chronos-7`
**Demo video (95 s, narrated):** [`docs/chronos7-demo.mp4`](docs/chronos7-demo.mp4)

![Chronos 8x4 GDSII Layout](docs/chronos5_gds_layout.png)

---

## The Idea in One Page

**The problem.** A protocol emulator ASIC is only as useful as the protocols it can speak, and the interesting protocols are the ones nobody listed when the chip was designed. Hard-wiring a fixed set of protocols into silicon gives speed but no future; a general-purpose CPU gives flexibility but wastes area and timing on everything except moving pins at exact cycles.

**The idea: one instruction format.** Chronos-7 takes the minimalist route. Each of its five lanes is a transport-triggered machine with a single 32-bit instruction format: every instruction moves a value from a source to a destination, and that is all it does. There is no opcode zoo, no special cases per protocol. A protocol is just a short program in SRAM saying which values move where, on which cycle. The lane itself is 462 lines of SystemVerilog, down from 1,121 in the previous generation, because there is almost nothing in it that is protocol-specific.

**The proof: protocols the design never saw.** Flexibility claims are cheap, so we tested the exact thing the competition asks for. In a blind synthesis test, 64 unknown protocol waveforms (half of them jittered) were generated after the design was frozen, and firmware was synthesized for each: **64/64 passed**. After the hardware freeze, a second blind challenge seeded from a public drand randomness round produced 16 novel protocols: **16/16 passed**. The 28 flagship protocols we ship (UART through 10BASE-T, CAN, SWD, JTAG) average 28.2 words and use at most 82 of the 256 words of lane SRAM, so the headroom for the next protocol is visible in the numbers, not just claimed.

**Three protocols at once.** The five lanes are independent, so different protocols run concurrently, not just one at a time. A demo composition loads the existing UART, SPI, and I2C flagship firmwares into three lanes and steps them in one shared cycle loop: UART sends `C7!`, SPI exchanges `0xA5`/`0x3C`, and I2C writes `0x9B` to `0x42`, with all three mid-frame simultaneously for 334 cycles and every wire decoded exact. Reproduce it with `cargo run --release -p chronos_tta --bin concurrent_3proto_demo`; the same scenario runs on Verilated RTL lanes as section 3.29 of `tta_verify`.

**Minimalism paid for itself.** Removing features did not cost performance; it bought it. The smaller lane closed timing at **75.48 MHz** in the worst process corner, above the 60 MHz nominal clock with +15.48 MHz margin, where the larger previous generation reached only 58.47 MHz and missed nominal at worst-case PVT. Area fell to **28,210 standard cells (−22.7%)**. The design passed the full Tiny Tapeout GDS flow, gate-level tests (9/9), and precheck.

The rest of this document is the evidence: a measured scorecard, the verification loop that made the design explorable, the design's evolution, reproduction commands, and an appendix on the verification machinery.

---

## 1. Executive Summary

**Chronos-7** unifies every strong engineering line of the Chronos project into **one cohesive, silicon-frozen submission**:

1. **1-Instruction-Format Transport-Triggered Silicon (`src/chronos_tta_lane.sv`, `462` lines vs. `1,121` in Chronos-6):**
   - **Zero-bubble `IF|EX` prefetch (`PIPE_IR=1`)**, `5× RM_IHPSG13_1P_256x32_c2_bm_bist` foundry SRAMs (`40 Kbit`), `FIFO_DEPTH=16`, **4-state universal Mealy `LUT16`** (`MLT-3 0x7866`, `Bipolar AMI 0x3CAA`, `Maj3 deglitch 0xAAE8`), **factored single-XOR MSB+reflected CRC32**, **full 2-FF CDC on all 16 protocol inputs**, **hardware open-drain clamp** (`logical_out` fix preserving released OD pins), and **Zero-Host Autonomous Meta-Lane DMA** (`XBAR dst = 5, 6, 7`).
   - **Post-RCX 3-corner $f_{\max}$:** **`75.48 / 119.96 / 181.41 MHz`** (`0` setup / `0` hold violations @ `13.5 ns` — **`+29.1%` SS over Chronos-6**, closing `60 MHz` nominal at worst-case PVT `1.08 V / 125 °C` with **`+15.48 MHz` margin!**).
   - **Signoff PPA:** **`28,210` stdcells (`−22.7%`)**, **`3,654` DFFs (`−8.7%`)**, **`56.35%` core util (`45.10%` stdcell)**, **`1.677 m` wirelength (`−31.0%`)**, **`201,236` vias (`−31.4%`)**, **`16m 17s`** full 5-metal local signoff (`3.77×` faster than Chronos-6's `1h 01m 20s`).
2. **Complete Submission & Verification Portfolio (Zero Thin Stubs):**
   - **`28/28` full-fidelity semantic real-rate flagships** (`789` words total, avg `28.2w`, max **`82/256w`**, **0 edge-only checks**!), **1,000,000/1,000,000 Verilator lockstep (`0` mismatches)**, **Apple `/usr/sbin/tcpdump` decode of BOTH UDP & ICMP 10BASE-T `.pcap` frames** (`0` bad checksum), and **`28` lossless `.asm` files** in [`firmware_tta/`](firmware_tta/) (4,096/4,096 random words round-trip!).
   - **`9/9` post-PnR Gate-Level Suite** (`44,551` cycles in **`0.230 s` = `193.56 kcycles/s`**) **+ green cocotb RTL (`0.78 s`) & GL (`16.43 s`) CI**.

---

## 2. Live Measured Scorecard (Chronos-7)

All **17/17** silicon SHA-256 hashes are frozen in [`docs/results/hardware_freeze.sha256`](docs/results/hardware_freeze.sha256):

| Dimension | Live Measured Result (**Chronos-7**) | Proof / Artifact |
| :--- | :--- | :--- |
| **Silicon Signoff** | **0 DRT DRC · 0 KLayout DRC (`160.29 s`) · 0 Antenna (`190` diodes) · 0 Netgen LVS** (`28,219 == 28,219` devs / `28,200 == 28,200` nets) · Official TT Precheck **PASS** (`16m 17s` wall) | [`chronos_min_signoff.json`](docs/results/chronos_min_signoff.json) |
| **3-Corner Post-RCX $f_{\max}$** | **`75.48 / 119.96 / 181.41 MHz`** (`0` setup/hold vios @ `13.5 ns`; SS slack `+0.2510 / +0.2877 ns`; `18.77 / 23.67 / 29.46 mW`) | [`pin_timing_3corner.json`](docs/results/pin_timing_3corner.json) |
| **Clock & Pin Skew (@39 fF)** | Setup clk skew **`524.5 / 402.4 / 399.6 ps`** · `uio` pin skew **`88.6r/78.6f` / `76.8r/63.4f` / `63.1r/56.8f ps`** | [`pin_timing_3corner.json`](docs/results/pin_timing_3corner.json) |
| **Protocol Portfolio** | **`28/28` full-fidelity semantic flagships** (`789w` total, max `82/256w`, **0 edge-only**), lossless `.asm` text assembler (`4,096/4,096` random words round-trip) | [`docs/protocol_portfolio.md`](docs/protocol_portfolio.md) · [`tta_flagships.json`](docs/results/tta_flagships.json) |
| **External Wire `tcpdump`** | Apple `/usr/sbin/tcpdump` clean decode of **10 Mbps Manchester UDP (`0x19C7F82F`) + ICMP (`0xF5919C2F`)**, zero bad cksum | [`tta_flagships.json`](docs/results/tta_flagships.json) |
| **Post-P&R Gate-Level Sim** | **`9/9` PASS (`44,551` cyc in `0.230 s` = `193.56 kcycles/s`)**, incl. GL 7 live hot-swap (`402` bg periods, `0` bad) & **GL 9 Zero-Host Meta-Lane (`CS_N=1`, `T=12c→20c`, `0c` jitter)** | [`gl_suite_report.json`](docs/results/gl_suite_report.json) |
| **Cocotb CI (RTL + GL)** | `test/test.py` `test_chronos7_smoke`: **RTL PASS (`0.78 s`) · Post-PnR GL PASS (`16.43 s`)** | [`test/test.py`](test/test.py) |
| **Blind Unknown-Proto Synth** | **`64/64` seeds PASS (`0.249 s`)** (`32/32` clean, `32/32` `±1c` jittered, `period<=1c 64/64`, `trap0xE2 64/64`) + 5-lane Meta-Lane `0c` jitter | [`tta_synth_report.json`](docs/results/tta_synth_report.json) |
| **Live `drand` Blind Challenge** | **Round `#6778070`** (`2027-01-01T03:12:00Z`, strictly post-freeze): **`16/16` novel** (`8/8` clean + `8/8` `±1c`, `0.064 s`) + `5/5` regression flagships PASS | [`docs/blind_challenge.md`](docs/blind_challenge.md) |
| **Blind Coding-Agent Trial (Try-1)** | **`pro`: `10/10` (100%) · `flash`: `8/10` (80%)** (**Phase B CRC/RX/Duplex: `8/8` = 100%!**) on **both RTL & frozen 28,210-cell post-PnR GL** (`20/20` ASM, `0` tool calls audited across 20 transcripts, unedited Try-1) | [`docs/blind_agent_trial.md`](docs/blind_agent_trial.md) · [`blind_agent_trial.json`](docs/results/blind_agent_trial.json) |
| **64-Way SWAR & Mutants** | `640k` cross-check `0` err · **`2,560/2,560` mutants killed in `0.0608 ms`** · **`18.90 Gcyc/s` dyn / `31.15 Gcyc/s` cmp (`348,758×` vs 5L `iverilog`)** | [`simd64_speedup_bench.json`](docs/results/simd64_speedup_bench.json) |
| **Splice Incremental DAG** | `cold_full` (`5/5`): `2,445.6 ms` · **`warm_noop` (`0/5`): `0.576 ms` (`4,246×`)** · `splice_1_fw`: `224.2 ms` · `splice_1_lean`: `209.0 ms` | [`splice_bench.json`](docs/results/splice_bench.json) |
| **Pure-Kernel Dual-Kernel Lean 4** | **`76` theorems (`33` `ChronosMin` + `43` `ChronosExec`)**, `0` forbidden axioms; `ChronosExec` replays **28/28 RTL sessions (`16,617` cyc)** + frame decoders (`pluplu-clang` `484.6 ms`) | [`chronos7_lean.json`](docs/results/chronos7_lean.json) · [`formal/lean/ChronosExec/`](formal/lean/ChronosExec/) |
| **SymbiYosys + EQY + Atlas** | **`16/16` SBY (`42/42` tasks, incl. `tta_isa_miter`, `tta_lane_safe`, `meta_dma_iso`, `chip_top_formal`)** · **`8/8` EQY (`18.40 s`)** · **`689,152`-check 4-state Atlas (`15.6 ms`, `0` err)** | [`formal/sby/`](formal/sby/) · [`atlas_proof_report.json`](docs/results/atlas_proof_report.json) |
| **Structural CDC & Reset Audit** | **PASS**: 1 clk (`clk`), 1 async rst (`rst_n`), **`3,654` DFFs**, `0` latches, **`3,659/3,659` `.CLK/.A_CLK` on `459` CTS nets**, full **2-FF sync on ALL 16 protocol pads** | [`cdc_report.txt`](docs/results/cdc_report.txt) |
| **Silicon-Physics & Virtual Lab** | **OpenSTA 6-corner PVT (`75.48/119.96/181.42 MHz`, `±10%` OCV, `3.5 ns` jitter, `t_res=10.79 ns` → `MTBF > 10¹³ yr`)** · **4-corner SDF (`t_co=1430/890/580 ps`, `0` err/X)** · **`7/7` analog stress + `3/3` neg controls (`1.23M` GL cyc, `7.13 s`, Cat5 UDP+ICMP `tcpdump` OK, `300k` 5L soak)** | [`docs/silicon_physics_verification.md`](docs/silicon_physics_verification.md) |
| **ECP5 FPGA Synthesis** | Yosys `synth_ecp5 -abc9`: **`5 DP16KD`, `7,596 LUT4` (`−46.5%` vs Chronos-6!), `2,616 TRELLIS_FF`, `590 CCU2C`, `0` problems (`6.89 s`)** — *disclosure: synthesis only, no physical FPGA/RP2350 bench run yet* | [`fpga_synth_report.txt`](docs/results/fpga_synth_report.txt) |
| **Host SDKs & WASM Playground** | C99 `chronos_host.h` (`0c` jitter on `620/465/744` edges on real Verilated 5L silicon) + RP2350 MicroPython; **Real Rust `wasm32-unknown-unknown` Playground (`90,974 B` `.wasm`, `PIPE_IR=1` live!)** | [`host/`](host/) · [`docs/playground/`](docs/playground/) |

---

## 3. The Verification Loop Is the Design Method

Chronos-7's minimalism was not a taste preference; it was what a fast verification loop made affordable to discover. The working rule from day one was that **feedback-loop speed is itself a design variable**: whenever a check was slow, the first move was to replace the checker, not to run it less often. Event-driven simulation (`iverilog`) was replaced by Verilator-compiled native models and then by purpose-built engines; the stock Lean kernel was replaced by two independent fast kernels; full re-verification after every edit was replaced by an incremental dependency DAG. Each replacement bought iterations, and the iterations are what produced the architecture.

The chain is concrete. Because a 64-way bit-sliced SWAR engine simulates at **31.15 Gcyc/s** — **348,758×** the 5-lane `iverilog` baseline — mutation testing stopped being a sampling exercise: **2,560/2,560 mutants are killed in 60.8 µs**, so the whole mutant set runs on every change instead of overnight. Because the Splice incremental DAG re-verifies a warm tree in **0.576 ms** (4,246× faster than cold), and the **76** pure-kernel Lean 4 theorems (`33` `ChronosMin` + `43` `ChronosExec` RTL replay & frame decoders) are re-checked by two independent kernels in **266.6 ms + 568.8 ms** (`ChronosMin`) / **484.6 ms** (`ChronosExec`), no gate in the loop is expensive enough to skip. `scripts/verify_fast.sh` runs the gates — freeze hashes, cargo tests, Verilator lint, Lean, SBY (42/42 tasks), EQY (8/8), the 689,152-check Atlas, CDC audit, gate-level suite, and the 1M-cycle lockstep — as parallel waves and reports wall time and effective parallelism, so the loop's own speed is measured, not assumed. Even signoff shrank from **1h 01m to 16m 17s**, and the post-P&R gate-level suite runs **9/9 in 0.230 s**.

That loop speed is why there are four generations in this repository instead of one. Chronos-5 and Chronos-6 explored a multi-format lane; Chronos-6's verification said, unambiguously, that it missed the 60 MHz nominal clock at the worst corner (58.47 MHz SS). With a slow loop, that result arrives too late to act on and the design ships anyway. Here it triggered a from-scratch rethink — Chronos-Min's single instruction format — and then Chronos-7, which keeps the 1-format lane and restores the full verification and protocol portfolio on top of it. The outcome of that exploration is the scorecard above: **75.48 MHz** at the SS corner with +15.48 MHz margin, 28,210 standard cells, and blind unknown-protocol synthesis at **64/64** plus a post-freeze drand-seeded challenge at **16/16**. None of those numbers required a bigger design; they required enough cheap iterations to find the smaller one and prove it.

The same distrust applies to the loop itself. AI-generated claims are treated as untrusted until a machine checks them (see [`AI_USAGE.md`](AI_USAGE.md)): silicon is pinned by 17/17 freeze hashes, wire behavior is decoded by an external `tcpdump`, and the blind challenges were seeded after the freeze so the design could not have been tuned to them. Details and reproduction commands for every engine named here are in the [Appendix](#appendix-verification-machinery) and [§5](#5-reproducing-everything).

---

## 4. Chronos Evolution

| Version | ISA / Lane SV | Stdcells | WL | Post-RCX $f_{\max}$ (SS / TT / FF) | Signoff Wall | Flagships | GL Sim | SWAR / Mutants | Lean 4 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| **Chronos-5** (`phase5`) | Multi / `~1,050` | `~36.3k` | `~2.48 m` | `54.57 / 88.30 / 135.99 MHz` | `~1h` | `23` core | `8/8` | — | `220` |
| **Chronos-6** (`cmos5l`) | Multi / `1,121` | `36,504` | `2.430 m` | `58.47 / 94.40 / 146.67 MHz` | `1h 01m 20s` | `39` (+73 arch) | `9/9` (`0.946s`) | `103` (`38.3s`) | `436` |
| **Chronos-Min** (`chronos-min`) | **1-fmt / `462`** | **`28,210`** | **`1.677 m`** | **`75.48 / 119.96 / 181.41 MHz`** | **`16m 17s`** | `12` | `3/3` | `29.52 G` / `64` | `23` pure |
| **Chronos-7** (`chronos-7`) | **1-fmt / `462`** | **`28,210`** | **`1.677 m`** | **`75.48 / 119.96 / 181.41 MHz`** | **`16m 17s`** | **`28` (0 stubs)** | **`9/9` (`0.230s`)** | **`31.15 G` / `2,560` (`61 µs`)** | **`76` pure (`33`+`43`, `0` bad ax)** |

---

## 5. Reproducing Everything

```bash
./scripts/check_hardware_freeze.sh                      # 17/17 frozen silicon SHA-256
cargo test --workspace --exclude chronos_sim            # incl. 4,096 random TTA asm round-trips
cargo run --release -p chronos_tta --bin tta_verify     # 1M lockstep + 28/28 flagships + tcpdump UDP/ICMP
cargo run --release -p chronos_tta --bin tta_synth_bench -- --seeds 64 --jitter-half
cargo run --release -p chronos_simd64 --bin simd64_bench # 2,560/2,560 mutants + 31.15 Gcyc/s SWAR
cargo run --release -p chronos_splice --bin splice_bench # 0.576 ms warm incremental DAG
./scripts/sim_gl.sh                                     # 9/9 post-P&R GL (0.230 s, Meta-Lane Test 9)
./scripts/phys_sta_sweep.sh                             # OpenSTA 6-corner PVT, OCV, jitter, load, MTBF
./scripts/sim_sdf_3corner.sh                            # 4-corner IOPATH SDF (t_co 1430/890/580 ps)
./scripts/sim_phys_bench.sh                             # 7/7 analog stress + 3/3 neg ctrls + tcpdump
./scripts/run_blind_agent_eval.sh                       # 20 Try-1 blind agent runs on RTL + post-PnR GL
./scripts/run_sby_parallel.sh                           # 16/16 SBY suites (42/42 tasks)
./scripts/eqy_chronos.sh                                # 8/8 EQY equivalence checks
./scripts/run_atlas_proof.sh                            # 689,152 exhaustive 4-state checks
./scripts/check_lean.sh ChronosMin                      # 33 pure-kernel thms (pluplu-clang + aitp)
./scripts/check_lean.sh ChronosExec                     # 43 pure-kernel RTL replay + frame decoder thms
python3 scripts/cdc_check.py                            # Structural RTL + GL CDC audit
./scripts/synth_fpga_check.sh                           # ECP5 Yosys synth (7,596 LUT4, 0 problems)
make host-sdk-test && ./scripts/test_host_sdk_silicon.sh # C99 + MicroPython SDKs on 5L silicon
```

See [`docs/isa_reference.md`](docs/isa_reference.md), [`docs/protocol_portfolio.md`](docs/protocol_portfolio.md), [`docs/blind_agent_trial.md`](docs/blind_agent_trial.md), [`docs/physical_limits.md`](docs/physical_limits.md), [`docs/competitive_benchmark.md`](docs/competitive_benchmark.md), and [`AI_USAGE.md`](AI_USAGE.md).
---

## Appendix: Verification Machinery

The verification loop behind the claims above, in detail:

2. **Ultra-Fast Verification Loop (`348,758×` SWAR + `0.576 ms` Splice + Pure-Kernel Dual-Kernel Lean 4):**
   - **64-way bit-sliced `u64` SWAR (`crates/chronos_simd64`):** **`640,000`** cross-check lane-cycles vs `TtaLane` (`0` mismatches), **`2,560/2,560` mutants killed in `0.0608 ms` (`60.8 µs`)**, Dynamic **`18.90 Gcyc/s`** (`211,582×` vs 5L `iverilog`), Compiled **`31.15 Gcyc/s`** (**`348,758×`** vs 5L `iverilog` / `69,750×` vs 5L-lane / `37,892×` vs 1L).
   - **Blood-inspired Typed-Effect Incremental DAG (`crates/chronos_splice`):** `cold_full` (`5/5`): **`2,445.6 ms`**, `warm_noop` (`0/5`): **`0.576 ms` (`4,246×`)**, `splice_1_fw`: **`224.2 ms`**, `splice_1_lean` (`pluplu-clang`): **`209.0 ms`**.
   - **Pure-Kernel Dual-Kernel Lean 4 (`formal/lean/ChronosMin.lean` + `ChronosExec`):** **`33` `ChronosMin` theorems** (`0` imports, `pluplu-clang` `266.6 ms` + `aitp` `568.8 ms`, `68,728` decls) **+ `43` `ChronosExec` theorems** covering cycle-exact replay of all **28 Verilated RTL flagship sessions (`16,617` cycles)**, `openDrainSafe_all_28` / `trapFree_all_28`, and protocol frame decoders (`uart_tx` `"ChronosTTA"`, `spi_master_m0` `0xA5`, WS2812B/DShot600 pulses, RX/CRC outputs; `pluplu-clang` `484.6 ms`, `70,855+` decls). Zero `sorryAx` / `Lean.ofReduceBool` / `Lean.trustCompiler`; regenerated via `scripts/gen_chronos_exec_traces.py` and `scripts/gen_chronos_exec_certs.py` (`.lean`).
