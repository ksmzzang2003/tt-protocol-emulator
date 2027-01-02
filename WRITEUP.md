# Chronos-7 (`tt_um_chronos`) — Technical Writeup

**Tiny Tapeout × Jane Street Protocol Emulator ASIC Competition**  
**Process:** IHP 130 nm CMOS5L (`ihp-sg13cmos5l`, 5-metal stack; routing `Metal2–Metal4`)  
**Allocation:** `8×4` Tiny Tapeout tiles (`1,724.16 × 710.64 µm`, `1.225 mm²` die)  
**Branch:** `chronos-7` · **Hardware Freeze:** `17/17` SHA-256 verified · **Cloud `gds` CI:** PASS (`650c82b`, identical silicon)

![Chronos-7 8x4 Signed-Off GDSII Die Render](docs/chronos7_gds_layout.png)

*Official Tiny Tapeout signed-off GDSII render of Chronos-7 (`tt_um_chronos`): five `256×32` foundry SRAM macros (2 top, 3 bottom) framing an open `28,210`-cell core at `56.35%` utilization (`0` DRC, `0` Antenna, `0` LVS, `75.48 MHz` slow-corner post-RCX).*

> **60-Second Judge Tour**
> - **Narrated Demo Video (`1080p`):** [`docs/chronos7-demo.mp4`](docs/chronos7-demo.mp4)
> - **Live Interactive Playground (Real Rust WASM, `28` Flagships + `10` Blind-Agent Try-1):** https://ksmzzang2003.github.io/tt-protocol-emulator/playground/
> - **Live 3D GDS Viewer (signed-off silicon):** https://ksmzzang2003.github.io/tt-protocol-emulator/
> - **Deep Dives:** [7-Layer Verification](docs/verification.md) · [Blind Agent Ablation (20 runs)](docs/blind_agent_trial.md) · [`$0` Silicon-Physics Lab](docs/silicon_physics_verification.md) · [Protocol Portfolio (28/28)](docs/protocol_portfolio.md) · [Physical Limits](docs/physical_limits.md) · [AI Usage](AI_USAGE.md)
> - **Verify locally in ~9 s:** `./scripts/check_hardware_freeze.sh && ./scripts/verify_fast.sh`

---

## 1. The Thesis: One Format, Any Protocol

A protocol emulator ASIC is only as valuable as the protocols nobody listed when the silicon was frozen. Hard-wiring UART, SPI, or I²C buys speed at the cost of flexibility; dropping in a general-purpose CPU buys flexibility at the cost of area, jitter, and timing closure.

**Chronos-7 takes the minimalist route: one uniform 32-bit transport-triggered instruction format.** Every instruction on every lane moves a value from one of 16 sources to one of 16 destinations, with an orthogonal guard, 4-bit side-set, and `0..31`-cycle hold delay:

| Bits | `[31:28]` | `[27:24]` | `[23]` | `[22]` | `[21]` | `[20:17]` | `[16]` | `[15:11]` | `[10:0]` |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| Field | `dst` | `src` | `cond` | `cinv` | `side` | `sval` | `opt` | `delay` | `imm11` |

There is no opcode zoo and no protocol-specific peripheral block. The entire execution lane ([`src/chronos_tta_lane.sv`](src/chronos_tta_lane.sv)) is **`462` lines of SystemVerilog** — down from `1,121` in Chronos-6 — yet packs everything real wire protocols actually share:
- **Zero-bubble `IF|EX` prefetch (`PIPE_IR=1`)**, `5× RM_IHPSG13_1P_256x32_c2_bm_bist` private foundry SRAMs (`40 Kbit` / `1,280` words), and `FIFO_DEPTH=16` (`ALLOW_SIMUL_FULL_PUSH(0)`).
- **4-state universal Mealy `LUT16` + sticky `RLC`:** NRZ (`0x000A`), NRZI (`0x0009`), 100BASE-TX **MLT-3** (`0x7866`), T1 **Bipolar AMI** (`0x3CAA`), and 1-cycle **3-tap majority EMI deglitcher** (`0xAAE8`).
- **Factored single-XOR 1..32-bit GF(2) CRC/LFSR:** Shares one XOR plane across MSB-first (`reflect=0`: USB, Ethernet, CAN, Sensirion) and reflected (`reflect=1`: Modbus RTU `0xA001`, 1-Wire `0x8C`, IEEE `0xEDB88320`).
- **Hardware safety & CDC:** Full **2-FF synchronizers on all 16 protocol inputs** (`ui_in[7:0]`, `uio_in[7:0]`), global open-drain clamp (`(od_mask & pin_out & pin_oe) == 0` every cycle), fail-safe `trap` Hi-Z disengage, and 24-pin autonomous reclaim mode.

---

## 2. The Verification Loop Is the Design Method

Chronos-7's minimalism was not a stylistic preference; it was what an ultra-fast verification loop made affordable to discover. Our rule from day one was that **feedback-loop speed is a design variable**: whenever a check was slow, we replaced the checker instead of running it less often.

- Replacing event-driven `iverilog` (`89.3 kcyc/s` 5-lane chip) with a **64-way bit-sliced `u64` SWAR engine** ([`crates/chronos_simd64`](crates/chronos_simd64/)) pushed simulation to **`20.38 Gcyc/s` (`228,237×` faster)** in the committed benchmark snapshot — turning mutation testing into a **`36.6 µs`** check over **`2,560/2,560` mutants**.
- Replacing full reruns with a **Blood-inspired typed-effect incremental DAG** ([`crates/chronos_splice`](crates/chronos_splice/)) cut warm no-op re-verification to **`0.576 ms` (`4,246×` vs. `2.45 s` cold)**.
- Replacing stock proof checking with **two independent non-Lean kernels (`pluplu-clang` + `aitp`)** checks all **`76` pure-kernel Lean 4 theorems** (`33` `ChronosMin` + `43` `ChronosExec` RTL replay) in under a second.

That loop speed is why four generations exist in this repo. Chronos-6 hit a hard wall: post-RCX slow-corner timing topped out at **`58.47 MHz`**, missing the `60 MHz` nominal clock at worst-case PVT (`1.08 V / 125 °C`). Because every check was cheap, we tore down the multi-format lane, built the 1-format TTA in **Chronos-Min**, and unified it with Chronos-6's full verification and protocol portfolio in **Chronos-7**. Minimalism paid for itself immediately: **`75.48 MHz` SS (`+15.48 MHz` margin above `60 MHz`)**, **`28,210` stdcells (`−22.7%`)**, **`1.677 m` wirelength (`−31.0%`)**, and **`16m 17s`** full 5-metal signoff (**`3.77×` faster** than Chronos-6's `1h 01m 20s`).

![Chronos 4-Generation Evolution & PPA](docs/figures/chronos_evolution_ppa.svg)

| Version | ISA / Lane SV | Stdcells | WL | Post-RCX $f_{\max}$ (SS / TT / FF) | Signoff Wall | Flagships | GL Sim | SWAR / Mutants | Lean 4 |
| :--- | :--- | ---: | ---: | :---: | ---: | ---: | :---: | :---: | :---: |
| **Chronos-5** (`phase5`) | Multi / `~1,050` | `~36.3k` | `~2.48 m` | `54.57 / 88.30 / 135.99 MHz` | `~1h` | `23` core | `8/8` | — | `220` |
| **Chronos-6** (`cmos5l`) | Multi / `1,121` | `36,504` | `2.430 m` | `58.47 / 94.40 / 146.67 MHz` | `1h 01m 20s` | `39` (+73 arch) | `9/9` | `103` (`38.3s`) | `436` |
| **Chronos-Min** (`chronos-min`) | **1-fmt / `462`** | **`28,210`** | **`1.677 m`** | **`75.48 / 119.96 / 181.41 MHz`** | **`16m 17s`** | `12` | `3/3` | `29.52 G` / `64` | `23` pure |
| **Chronos-7** (`chronos-7`) | **1-fmt / `462`** | **`28,210`** | **`1.677 m`** | **`75.48 / 119.96 / 181.41 MHz`** | **`16m 17s`** | **`28` (0 stubs)** | **`9/9` (`0.473s`)** | **`20.38 G` / `2,560` (`36.6 µs`)** | **`76` pure (`33`+`43`)** |

---

## 3. Unique Silicon Capability: Zero-Host Autonomous Meta-Lane DMA

Because every instruction is a single uniform 32-bit word with `delay` packed inside the lower 16 bits, Chronos-7 unlocks **on-chip self-modifying protocol hardware without a host MCU**:

```mermaid
flowchart LR
    EXT["Unknown External Wire"] -->|"2-FF Sync"| L0["Lane 0: meta_self_synth (32w)"]
    L0 -->|"XBAR dst=5,6,7 (CS_N=1)"| DMA["chronos_host_spi (Meta-Lane DMA, 27 FFs)"]
    DMA -->|"Halted-Lane Guard"| L1["Lane 1 SRAM (Rewritten Live)"]
    L2["Lane 2: Background Peer"] -.->|"0c jitter"| OUT["uio Pads"]
    L3["Lane 3: Background Peer"] -.->|"0c jitter"| OUT
```

In **Post-PnR Gate-Level Test 9** (on the frozen `28,210`-cell netlist, with `CS_N = 1` held high forever), Lane 0 measures an unknown wire, synthesizes fresh 32-bit TTA instructions on-chip, sends them through crossbar virtual ports `dst = 5, 6, 7` (`META_CTRL`, `META_LO`, `META_HI_COMMIT`), rewrites Lane 1's SRAM, and hot-swaps its output period **`T = 12c → 20c`** — while peer Lanes 2 and 3 keep running with **`0` cycles of jitter**. Strict Host SPI priority and the halted-lane write guard are proven formally by **`meta_dma_iso.sby` (`rIC3`)** and **`ChronosMin`**.

---

## 4. Proving Flexibility on Protocols the Chip Never Saw

Flexibility claims are easy to make and hard to prove. We tested Chronos-7 with **three independent post-freeze blind benchmarks**:

1. **64-Seed Blind Unknown-Protocol Synthesis (`0.249 s`):** `64/64` synthesized and passed (`32` clean + `32` `±1c` jittered, `period <= 1c`, malformed glitch `trap(0xE2)` verified `64/64`).
2. **Live `drand` Post-Freeze Blind Challenge ([`docs/blind_challenge.md`](docs/blind_challenge.md)):** Seeded from public `api.drand.sh` round **`#6778070`** (`2027-01-01T03:12:00Z`, strictly after the hardware freeze): **`16/16` novel protocols PASS** (`8/8` clean + `8/8` `±1c`, `0.064 s`) + `5/5` regression flagships PASS.
3. **20-Run Zero-Tool Try-1 Blind Coding-Agent Ablation ([`docs/blind_agent_trial.md`](docs/blind_agent_trial.md)):** Isolated subagents with **`tool_calls = 0`** across all 20 audited transcripts, zero repository reads, zero example firmwares, and zero simulator retries wrote **10 never-before-seen real-world wire protocols** executed verbatim on **both Verilated RTL and the frozen `28,210`-cell post-PnR netlist**:
   - **Phase A (baseline [`docs/isa_reference.md`](docs/isa_reference.md), 6 TX + Open-Drain):** `pro` (`gemini-helium-tiered-xhigh`) **`6/6` (100%)** · `flash` (`gemini-4-hydrogen-tiered-high`) **`4/6` (66.7%)** — both misses shared one root cause (`shl r0` assumed to shift by `r1=8` instead of `1` bit; timing, flags, and 5-ones bit-stuffing all passed!).
   - **Phase B (after 3 general doc clarifications, 4 harder unseen protocols — HW CRC-8, self-clocked Bi-Phase Mark RX, master-clocked SSI encoder RX, and full-duplex 3-wire Microwire slave):** **`pro 4/4` (100%) · `flash 4/4` (100%)** — lifting `flash` by **`+33.3 pp`** and proving **ISA clarity**, not silicon limits, drove the Phase-A gap (`flash` even wrote tighter programs: `18–38w` vs. `37–253w`!).
   - **Grand Total:** **`20/20` assembled & round-tripped · `18/20` RTL & Post-PnR GL · `20/20` RTL↔GL parity**.

![Zero-Tool Blind Coding-Agent Flexibility Ablation](docs/figures/blind_agent_ablation.svg)

---

## 5. Protocol Portfolio & Concurrent Multi-Lane Operation

All **28/28** flagship programs in [`firmware_tta/`](firmware_tta/) are **full-fidelity, semantically decoded, real-rate protocols with zero edge-counted stubs** (`789` words total, avg `28.2w`, max **`82 / 256` = `32.0%`** of one lane's SRAM — leaving over two-thirds of every lane free for future protocols). Complete table: [`docs/protocol_portfolio.md`](docs/protocol_portfolio.md).

- **Core Serial & Bidir:** UART TX/RX, SPI M0/M3/Slave, QSPI, I²C Master/Slave (HW OD), 1-Wire (reflected `CRC-8/0x8C`), PS/2 (HW OD).
- **High-Speed & Line Codes:** USB LS TX/RX (NRZI + `RLC` + SE0), **10BASE-T Manchester UDP & ICMP** (both decoded cleanly by **Apple `/usr/sbin/tcpdump`**), 10BASE-T RX (`CRC-32`), 4-state Mealy **MLT-3** & **Bipolar AMI**, `Maj3` EMI deglitcher.
- **Automotive, Debug, Control & Autonomous:** CAN 2.0A (HW OD + `CRC-15`), Modbus RTU TX/RX (native reflected `CRC-16/0xA001`), WS2812B (`800 kHz`), DShot600 (`600 kbps`), I²S stereo audio, ARM SWD, IEEE 1149.1 JTAG, SPI→UART crossbar bridge, and `meta_self_synth`.
- **Three Protocols Simultaneously:** `cargo run --release -p chronos_tta --bin concurrent_3proto_demo` loads UART (`"C7!"`), SPI (`0xA5/0x3C`), and I²C (`0x42 → 0x9B`) into three lanes in one shared cycle loop: **334 cycles with all three mid-frame simultaneously**, every wire decoded exact.

---

## 6. Verification Architecture & `$0` Silicon-Physics Virtual Lab

Every claim in this paper is backed by **7 independent verification layers** documented in full in [`docs/verification.md`](docs/verification.md):

![7-Layer Verification Pyramid & Feedback-Loop Speed](docs/figures/verification_pyramid.svg)

To push rigor as close to physical silicon as possible on a **`$0` budget**, we also built a 3-pillar **Silicon-Physics Virtual Lab** ([`docs/silicon_physics_verification.md`](docs/silicon_physics_verification.md)):

![$0 Silicon-Physics Virtual Lab Dashboard](docs/figures/silicon_physics_dashboard.svg)

- **OpenSTA 3.1.0:** 6-corner PVT (`75.48 / 119.96 / 181.42 MHz` exact `1.2 V` rail; `117.35 / 178.98 / 248.55 MHz` `1.5 V` stdcell logic headroom), `±10%` thermal-gradient OCV PASS (`±15%` hold limit), `3.50 ns` clock jitter/droop PASS (`4.00 ns` FAIL), PCB load sweep, and real 2-FF sync metastability (`t_res = 10.79 ns` SS → `log10(MTBF_yr) = 13.16..104.29`).
- **4-Corner Post-PnR `IOPATH` SDF (`iverilog 13.0 -gspecify`):** `slow_60mhz`, `typ_60mhz`, `fast_60mhz`, `slow_74p1mhz` — `0` SDF errors, `0` X-glitches, `0` OD violations (`t_co = 1,430.0 > 890.0 > 580.0 ps` rise, `1,420.0 > 890.0 > 580.0 ps` fall).
- **Continuous-Time Analog Channel Stress (`1,232,458` post-PnR GL cycles, `8.87 s`):** **`7/7` physics tests + `3/3` negative controls PASS** — `±2%` UART drift, 3 RC corners + `120c` I²C clock stretch, `16/16` jitter/metastability phases, `256/256` EMI spikes rejected, 100 m Cat5 UDP+ICMP decoded by Apple `/usr/sbin/tcpdump`, `300,000`-cycle 5-lane soak (`0` errors/contention), and `16/16` async brownout resets + `trap(0xE2)` Hi-Z.

---

## 7. Honest Limits, Proof Boundaries & AI Usage

We disclose every limitation explicitly rather than hiding behind aggregate numbers (full list: [`docs/physical_limits.md`](docs/physical_limits.md)):
1. **No physical FPGA or RP2350 bench capture yet:** Lattice ECP5 synthesis is clean (`5 DP16KD`, `7,596 LUT4`, `−46.5%` vs Chronos-6, `0` problems), and our C99/MicroPython Host SDKs run cleanly on Verilated 5-lane silicon, but all verification is foundry-model/simulation-based (`$0` hardware budget).
2. **Integer-cycle edge resolution:** `16.7 ns` step at `60 MHz` (no sub-cycle delay lines).
3. **`iverilog` SDF simulator boundary:** `65,271` top-level `INTERCONNECT` lines and `5` SRAM blocks are omitted in `vvp` due to parser/speed limits (covered exhaustively by `OpenSTA 3.1.0` on `tt_um_chronos.nom.spef`).
4. **AI-assisted development & blind trial disclosure:** See [`AI_USAGE.md`](AI_USAGE.md). Every AI-authored artifact is checked by deterministic non-AI engines; our 20-run zero-tool blind agent trial used two isolated Gemini model tiers (not external human volunteers) and preserves both Phase-A `flash` failures verbatim.

---

## 8. Live Measured Scorecard & Reproduction

| Dimension | Live Measured Result (**Chronos-7**) | Proof / Artifact |
| :--- | :--- | :--- |
| **Silicon Signoff** | **`0` DRT DRC · `0` KLayout DRC (`160.29 s`) · `0` Ant (`190` diodes) · `0` LVS** (`28,219 == 28,219` devs / `28,200 == 28,200` nets) · Official TT Precheck **PASS** (`16m 17s`) · **Cloud `gds` ✅** | [`chronos_min_signoff.json`](docs/results/chronos_min_signoff.json) |
| **3-Corner Post-RCX $f_{\max}$** | **`75.48 / 119.96 / 181.41 MHz`** (`0` setup/hold vios @ `13.5 ns`; `18.77 / 23.67 / 29.46 mW`; `uio` typ skew `76.8r / 63.4f ps`) | [`pin_timing_3corner.json`](docs/results/pin_timing_3corner.json) |
| **Protocol Portfolio** | **`28/28` zero-stub flagships** (`789w`, max `82/256w`), `4,096/4,096` asm RT, `334c` concurrent 3-proto, **UDP+ICMP `tcpdump` OK** | [`tta_flagships.json`](docs/results/tta_flagships.json) |
| **Post-P&R Gate-Level Sim** | **`9/9` PASS (`44,551` cyc, `0.473 s`)** incl. GL 7 hot-swap & **GL 9 Zero-Host Meta-Lane (`CS_N=1`, `0c` jitter)** + cocotb CI ✅ | [`gl_suite_report.json`](docs/results/gl_suite_report.json) |
| **Blind Flexibility Proofs** | **`64/64` synth** · **`drand #6778070` `16/16` novel** · **20-run zero-tool Try-1 GL (`pro 10/10`, `flash 8/10`, Phase B `8/8`!)** | [`blind_challenge.md`](docs/blind_challenge.md) · [`blind_agent_trial.md`](docs/blind_agent_trial.md) |
| **SWAR & Incremental DAG** | **`20.38 Gcyc/s` cmp (`228,237×` vs 5L `iverilog`)** · **`2,560/2,560` mutants in `36.6 µs`** · **`0.576 ms` warm DAG (`4,246×`)** | [`simd64_speedup_bench.json`](docs/results/simd64_speedup_bench.json) · [`splice_bench.json`](docs/results/splice_bench.json) |
| **Formal & Lean 4** | **`76` pure-kernel Lean 4 (`33` `ChronosMin` + `43` `ChronosExec`, `0` bad ax)** · **`16/16` SBY (`42/42`)** · **`8/8` EQY** · **`689,152` Atlas** · **CDC PASS** | [`chronos7_lean.json`](docs/results/chronos7_lean.json) · [`docs/verification.md`](docs/verification.md) |
| **`$0` Silicon-Physics Lab** | **6-corner PVT (`±10%` OCV, `MTBF>10¹³ yr`)** · **4-corner SDF (`1,430/890/580 ps`)** · **`7/7+3/3` analog (`1.23M` GL cyc, Cat5 `tcpdump`)** | [`silicon_physics_verification.md`](docs/silicon_physics_verification.md) |
| **Tooling & Playground** | C99 + MicroPython Host SDKs · **Real Rust WASM Playground (`90,974 B`, `28` flagships + `10` blind-agent Try-1)** · ECP5 `7,596 LUT4` synth | [`docs/playground/`](docs/playground/) · [`host/`](host/) |

```bash
./scripts/check_hardware_freeze.sh && ./scripts/verify_fast.sh   # 17/17 freeze + 16/16 parallel gates (~8.6 s)
cargo run --release -p chronos_tta --bin concurrent_3proto_demo  # UART + SPI + I2C concurrent (334c overlap)
./scripts/phys_sta_sweep.sh && ./scripts/sim_sdf_3corner.sh && ./scripts/sim_phys_bench.sh
./scripts/run_blind_agent_eval.sh                                # 20 Try-1 blind agent runs on RTL + post-PnR GL
```

*Docs index:* [`README.md`](README.md) · [`docs/verification.md`](docs/verification.md) · [`docs/isa_reference.md`](docs/isa_reference.md) · [`docs/protocol_portfolio.md`](docs/protocol_portfolio.md) · [`docs/blind_agent_trial.md`](docs/blind_agent_trial.md) · [`docs/silicon_physics_verification.md`](docs/silicon_physics_verification.md) · [`docs/physical_limits.md`](docs/physical_limits.md) · [`docs/competitive_benchmark.md`](docs/competitive_benchmark.md) · [`AI_USAGE.md`](AI_USAGE.md)
