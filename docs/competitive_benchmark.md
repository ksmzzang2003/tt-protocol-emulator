# Chronos-6 vs. Public Competitor Analysis (Updated Jan 1, 2027)

Comprehensive benchmark of **Chronos-6 Lean-Forge** (`tt_um_chronos`, `5L_256x32_F16_2FF_REFL_M4_META`, frozen & tagged at **`phase11-chronos6-lean-forge-v1`**, commit `e9ec37f`) against **26 publicly available entries** for the **Tiny Tapeout × Jane Street Protocol Emulator ASIC Competition** (`ihp-sg13cmos5l`, `8×4` tiles, 24 digital I/Os, deadline Jan 18, 2027), grounded in the **verbatim official blog criteria** ([blog.janestreet.com/protocol-emulator-asic-competition](https://blog.janestreet.com/protocol-emulator-asic-competition/)).

> [!NOTE]
> **Snapshot dates:** Our metrics reflect **Chronos-6 (`phase11-chronos6-lean-forge-v1`, 2027-01-01)** — exact live local outputs from this repository (no newer hardware/verification version exists). Competitor attributes below come strictly from each repository's public README, description, and GitHub Actions CI status collected on **2026-12-30** (not re-scraped). Unreported numbers are marked `—` rather than estimated.

---

## 0. Chronos-7 (`chronos-7`) vs. Chronos-Min vs. Chronos-6 — Head-to-Head

**Chronos-7 (`chronos-7`)** unifies **`chronos-min`'s** superior 1-format TTA silicon (`75.48 / 119.96 / 181.41 MHz`, `28,210` stdcells, `1.677 m` WL, `16m 17s` signoff) and ultra-fast verification engine (`31.15 Gcyc/s` SWAR, `0.576 ms` Splice, pure-kernel Lean 4) WITH **Chronos-6's** complete submission artifacts (`28/28` semantic flagships / `0` stubs, `9/9` post-PnR GL, green cocotb RTL+GL CI, `2,560/2,560` SWAR mutants, `16/16` SBY incl. `tta_isa_miter`, `8/8` EQY, `689k` Atlas, `64/64` blind synth, live `drand` round `#6778070`, real Rust WASM `90,974 B`, silicon-verified C99/MicroPython SDKs, and `7,596 LUT4` ECP5 synth!).

| Metric | Chronos-6 (`cmos5l`, `e9ec37f`) | Chronos-Min (`chronos-min`) | **Chronos-7 (`chronos-7`)** |
|---|---:|---:|---:|
| **ISA Formats / Lane SV Lines** | Multi-format / `1,121` lines | 1 uniform / `462` lines | **1 uniform / `462` lines** |
| **Stdcells / DFFs / Macros** | `36,504` / `4,004` / `5` | `28,210` / `3,654` / `5` | **`28,210` / `3,654` / `5` (−22.7%)** |
| **Core Util / Wirelength / Vias** | `64.71%` / `2.430 m` / `293,306` | `56.35%` / `1.677 m` / `201,236` | **`56.35%` / `1.677 m` / `201,236` (−31.0% WL)** |
| **Post-RCX $f_{\max}$ (SS / TT / FF)** | `58.47 / 94.40 / 146.67 MHz` | `75.48 / 119.96 / 181.41 MHz` | **`75.48 / 119.96 / 181.41 MHz` (+29.1% SS)** |
| **Full 5-Metal Signoff Wall** | `1h 01m 20s` | `16m 17s` | **`16m 17s` (3.77× faster, 0 DRC/Ant/KL/LVS/Precheck)** |
| **Cocotb CI (RTL + GL)** | PASS | Failed (`chronos_lane.sv` ref) | **PASS (RTL `0.78 s` + GL `16.43 s`)** |
| **Semantic Flagships (0 stubs)** | `39` (+73 archive) | `12` | **`28/28` (`789w`, max `82w`, UDP+ICMP `tcpdump`, `.asm` round-trip)** |
| **Post-PnR Gate-Level Suite** | `9/9` (`0.946 s`) | `3/3` | **`9/9` (`0.230 s`, `193.56 kcyc/s`, Meta-Lane Test 9!)** |
| **Blind Synth / Live `drand` / Agents** | `64/64` / `#6776025` (5.1) / — | — / — / — | **`64/64` (`0.249 s`) / `#6778070` (`16/16`) / `10/10` pro, `8/10` flash Try-1 GL (`B: 8/8`)** |
| **SWAR Throughput / Mutants** | `103/103` (`38.30 s`) | `29.52 Gcyc/s` / `64/64` | **`31.15 Gcyc/s` (`348,758×`) / `2,560/2,560` (`0.0608 ms`!)** |
| **Incremental Verifier (`chronos_splice`)** | `5.42 s` warm | `0.517 ms` warm | **`0.576 ms` warm (`4,246×`) / `224 ms` 1-FW / `209 ms` 1-Lean** |
| **SBY / EQY / 4-State Atlas** | `18/18` (`48`) / `8/8` / `689k` | `9/9` / — / — | **`16/16` (`42`, incl. `tta_isa_miter`) / `8/8` / `689,152` (`0` err)** |
| **Dual-Kernel Lean 4 (pure kernel)** | `436` thms (`277/519 ms`) | `23` thms (`250/558 ms`) | **`76` thms (`33` `ChronosMin` + `43` `ChronosExec` RTL replay, `0` bad ax)** |
| **Silicon-Physics Virtual Lab (`\$0`)** | — | — | **6-corner PVT (`±10%` OCV, `MTBF>10¹³ yr`) · `4/4` SDF · `7/7`+`3/3` analog (`1.23M` GL cyc)** |
| **ECP5 FPGA Synth (synth only)** | `14,203 LUT4` / `2,966 FF` | — | **`7,596 LUT4` (−46.5%) / `2,616 FF` (`0` prob, `6.89 s`)** |
| **Real Rust WASM Playground** | `122,484 B` | — | **`90,974 B` (−25.7%, real `chronos_tta` `PIPE_IR=1`)** |

---

## 0b. Historical: Chronos-Min (`chronos-min` branch) vs. Chronos-6 (`cmos5l`)

Branch **`chronos-min`** replaces the multi-format `chronos_lane.sv` (`1,121` lines) with **`chronos_tta_lane.sv` (`462` lines)** — a **1-instruction-format Transport-Triggered Architecture (`PIPE_IR=1` zero-bubble `IF|EX` prefetch)** — while keeping the exact 5-lane `256×32` SRAM, `FIFO_DEPTH=16`, 4-state Mealy `LUT16`, reflected single-XOR CRC32, 2-FF CDC, and Zero-Host Meta-Lane DMA architecture, AND adds a **`330,534×` (`29.52 Gcyc/s`) 64-way bit-sliced SWAR + Blood-inspired incremental DAG verification loop**. *(All `Chronos-6` data below remains preserved verbatim from `cmos5l` commit `e9ec37f`.)*

| Metric | Chronos-6 (`cmos5l`, `e9ec37f`) | **Chronos-Min (`chronos-min`)** | Delta / Speedup |
|---|---:|---:|---:|
| **ISA Formats / Lane SV Lines** | Multi-format / `1,121` lines | **1 uniform format / `462` lines** | **−58.8% lane RTL** |
| **Stdcells / DFFs / Macros** | `36,504` / `4,004` / `5` | **`28,210` / `3,654` / `5`** | **−22.7% stdcells / −8.7% DFFs** |
| **Core Util / Stdcell Util** | `64.71%` / `55.62%` | **`56.35%` / `45.10%`** | **−8.36 pp / −10.52 pp** |
| **Wirelength / Vias** | `2.430 m` / `293,306` | **`1.677 m` / `201,236`** | **−31.0% WL / −31.4% vias** |
| **Post-RCX $f_{\max}$ (SS / TT / FF)** | `58.47 / 94.40 / 146.67 MHz` (`17.2 ns`) | **`75.48 / 119.96 / 181.41 MHz` (`13.5 ns`)** | **+29.1% SS / +27.1% TT / +23.7% FF** |
| **Setup / Hold Slack (SS `1.08V/125°C`)** | `+0.0983 / +0.3221 ns` (`0` vios @ `17.2 ns`) | **`+0.2510 / +0.2877 ns` (`0` vios @ `13.5 ns`)** | **Closes `60 MHz` w/ `+15.48 MHz` SS margin** |
| **Setup Clk Skew (SS / TT / FF)** | `630.9 / 456.6 / 417.8 ps` | **`524.5 / 402.4 / 399.6 ps`** | **−16.9% SS skew** |
| **`uio` Pin Skew @39 fF (SS / TT / FF)** | `90.7r/76.2f` / `103.1r/90.0f` / `105.3r/99.9f ps` | **`88.6r/78.6f` / `76.8r/63.4f` / `63.1r/56.8f ps`** | **−25.5%r / −29.6%f TT** |
| **Power @ Signoff Period (SS / TT / FF)** | `15.89 / 20.01 / 24.88 mW` (@ `58.1 MHz`) | **`18.77 / 23.67 / 29.46 mW`** (@ `74.1 MHz`) | Lower energy/cycle (`1.27×` higher freq) |
| **Full 5-Metal `harden_local.sh all`** | `1h 01m 20s` | **`16m 17s`** | **`3.77×` faster** |
| **DRT / Post-DRT Antenna Repair** | `29m 37.7s` / `23m 43.2s` | **`6m 13.2s` / `4m 03.0s`** | **`4.75×` / `5.85×` faster** |
| **Signoff Gates (DRT/Ant/KL DRC/LVS/Precheck)** | `0 / 0 / PASS (182.87s) / 36,513==36,513 / PASS` | **`0 / 0 / PASS (160.29s) / 28,219==28,219 / PASS`** | **All 5 PASS** |
| **Post-PnR Gate-Level Sim** | `9/9` GL (`0.946 s`) | **`3/3` GL (`meta_self_synth`, `uart_tx`, `i2c_master_od`)** | **0 peer jitter / 0 OD vios** |
| **Protocol Code Density (actual words)** | `uart=14, spi=10, i2c=63, eth=158, meta=45` | **`uart=13, spi=13, i2c=31, eth=82, meta=32`** | **2.0× I²C / 1.93× Eth / 1.41× Meta** |
| **Verification Throughput (`Gcyc/s`)** | Verilator `~0.14–7 Mcyc/s` | **`chronos_simd64`: `18.81 Gcyc/s` dyn / `29.52 Gcyc/s` cmp** | **`210,670×` / `330,534×` vs 5L `iverilog`** |
| **64-Way Parallel Mutant Sweep** | `103/103` in `38.30 s` | **`64/64` in `0.0330 ms` (`33 µs`)** | **SWAR single-pass** |
| **Incremental Verifier (`chronos_splice`)** | `verify_fast.sh` `5.42 s` warm / `251.02 s` cold | **`0.517 ms` warm / `170.9 ms` 1-FW / `204.9 ms` 1-Lean / `2.31 s` cold** | **`4,469×` warm vs cold** |
| **Formal Proofs (SBY + Dual-Kernel Lean 4)** | `18/18` SBY (`48/48` tasks) + `436` thms (`277/519 ms`) | **`9/9` SBY (`rIC3` `1 s`) + `23` pure-kernel `ChronosMin` thms (`250.2 / 558.1 ms`, `68,709` decls, `0` `bv_decide`/`ofReduceBool`)** | **100% pure-kernel clean** |

*(Honest `Chronos-Min` caveats: `12/12` full-fidelity real-rate flagships vs `Chronos-6`'s `39` flagships + `73` archive FWs; `3/3` GL smoke tests vs `9/9`; `64/64` SWAR datapath mutants vs `103/103` multi-engine mutants; still simulation-only with no physical FPGA/RP2350 hardware bench capture or demo video yet; `info.yaml` `author`/`discord` still placeholders.)*

---

## 1. Official Jane Street Judging Criteria (Verbatim Mapping)

From *"How will entries be judged?"* in the official blog post (Ben Devlin & Anish Singhani, Sep 10, 2026):

> *"There's no fixed weighting. **Flexibility is the main thing:** can the chip be reprogrammed to support protocols it wasn't designed for? Beyond that, we'll look at **which protocols you demonstrate**, **anything unique your architecture makes possible**, and **how you designed and verified it**. A design with fewer protocols but a strong architecture and verification approach can definitely be competitive. We'll also **weigh your write-up heavily**, how easy it is to read, and how clearly it explains any new techniques or flows you introduce."*

| Official Axis | What Judges Explicitly Reward | Chronos-6 Status (`phase11-chronos6-lean-forge-v1`) |
|---|---|---|
| **1. Flexibility *(Primary)*** | Reprogrammable for protocols it wasn't designed for; **zero** hardcoded UART/SPI/I²C blocks | **PROVEN (`Chronos-6`):** Zero hardcoded protocol blocks across 5 identical 32-bit direct-SRAM lanes (`5× 256×32` = 40 Kbit). **4-state universal Mealy `LUT16`** (`lut16[15:4] == 0` backward-compatible; full 16b unlocks MLT-3 `0x7866`, Bipolar AMI `0x3CAA`, 3-tap Maj3 deglitch `0xAAE8`) + **factored single-XOR MSB+reflected CRC** (`1..32b`, native `0xA001`/`0x8C`/`0xEDB88320`) + **64/64 blind capture→infer→synth→hot-swap** (`0.383 s`, single-burst `FIFO16`, `0c` bg jitter across `294,832` edges, `seed 0` dual-kernel Lean 4 `220.9 / 416.5 ms`). *(Earlier `drand` round `#6776025` was run on the Chronos-5.1 freeze, not re-run on Chronos-6.)* |
| **2. Protocols Demonstrated** | Baseline: UART, SPI, I²C. Stretch: LS USB, 10BASE-T. Extras: JTAG, SWD, PS/2, CAN. More on-chip line coding/CRC/clock recovery = better | **PROVEN (`39` Flagships + `73` Archive = `112` FWs):** Leads with **39 Tier-1 full-fidelity flagship firmwares** (incl. UART, SPI M0–M3/slave, QSPI, I²C master/slave/auto-target, USB 1.1 LS + FS 12M, 10BASE-T TX/RX + RMII 100M, CAN 2.0B, 1-Wire, Modbus RTU native reflected `0xA001`, WS2812B, DShot600, I²S, SWD, JTAG, PS/2, SPI→UART bridge, Understudy, Active Interposer, wire capture, fault injector, `mlt3_100basetx_tx`, `ami_t1_4state_tx`, `deglitch_rx`, `meta_self_synth`) + **73 Tier-2 post-freeze archive demos** (scaled dividers transparently disclosed in [`protocol_portfolio.md`](protocol_portfolio.md)). **`30/30` semantic BFM suites (`0` edge-only, `0.120 s`)** + **`6/6` multi-layer interop (`0.008 s`)** + **Apple `/usr/sbin/tcpdump` decode** of raw Manchester `.pcap` (`IEEE 802.3 + IPv4 + ICMP` 42B `0xb1a8127e` & `UDP` 54B `0x974c4986`, 0 bad cksum). |
| **3. Unique Capability** | *"Anything unique your architecture makes possible"* | **PROVEN ON POST-P&R GATES (`9/9` GL, `0.946 s`):** **Zero-host autonomous on-chip Meta-Lane DMA** (`XBAR dst=5,6,7 → chronos_host_spi.sv`, `CS_N = 1` forever): Lane 0 measures an external wire, synthesizes fresh 32-bit Chronos instructions on-chip, rewrites Lane 1 SRAM, and hot-swaps **`T=12c → 20c`** with **`0c` jitter on peer Lanes 2 & 3** (**GL Test 9**). Plus **live host-driven single-lane hot-swap** (**GL Test 6**: `822/603/1004` edges, `0c` jitter), **fail-safe trap Hi-Z disengage** (**GL Test 7**), **5-lane real-protocol zoo** (**GL Test 8**), **24-pin reclaim** (**GL Test 5**), **Understudy 8/8 failover** (`Suite 18`), **Active Bus Interposer/Firewall** (`Suite 19`), and **`chronos_dsl`** timing-typed compiler. |
| **4. Design & Verification Methodology** | Novel HDL, formal proofs, constrained random fuzz, AI-assisted verification disclosure, **gate-level simulation** (*"strongly recommended"*), passing TT flow + precheck | **PROVEN & SIGNED OFF:** Rust SSOT → SV + Lean 4.38 (**`436` audited thms**, `0` forbidden axioms, dual-checked by `pluplu-clang` **`277.1 ms`** + `aitp` **`518.5 ms`** over `69,765` decls), incl. **`CellForge`** (`6/6` micro match ABC `14c / 128.82 µm²` + **macro `chronos_crc32` `351→222` cells `−36.75%` / `3,392.78→2,363.86 µm²` `−30.33%`**, `SAT=PASS`), **`NCOProof`** (`<1` tick drift forever + 15 ppm certs), **`Machine`** (16-opcode safety + Meta-Lane non-interference), **`SuperOpt`** (`5` fusions, `11` consts `19→15` words `−21.1%`). **`18/18` SBY suites = `48/48` tasks** (`rIC3` unbounded + `bitwuzla`, incl. `isa_rtl_miter`, `chip_top_formal`, `meta_dma_iso`), **`8/8` module EQY**, **`689,152`-check 4-state Atlas** (`0` err), **`2,500/2,500` fault stress** (`0.832 s`), **`103/103` (`100.0%`) mutation tests** (`38.30 s`), **CDC audit PASS** (`4,004` DFFs, `0` latches, `504` CTS nets, full 2-FF sync on all 16 protocol inputs), **`9/9` post-P&R GL sim**, local **0 DRT DRC / 0 KLayout DRC (`182.87 s`) / 0 Ant / 0 LVS (`36,513` devs / `36,307` nets) / TT Precheck PASS**, **17/17 HW freeze SHA-256**, and [`AI_USAGE.md`](../AI_USAGE.md). |
| **5. Write-Up, Toolchain & Demos** | Readable `WRITEUP.md`, ISA docs, assembler + examples, optional browser/video/hardware demos (*"weighed heavily"*) | **COMPLETE (sim/WASM; no video or physical bench yet):** Judge-first [`WRITEUP.md`](../WRITEUP.md) + [`physical_limits.md`](physical_limits.md) + [`AI_USAGE.md`](../AI_USAGE.md) + self-contained 4-tab [**Real Rust WASM Playground**](playground/index.html) (`122,484 B` `wasm32-unknown-unknown`, 4-state `LUT16` live, 39 Flagships + 73 Archive, 3-corner skew, `CellForge` + `SuperOpt` data) + [**C99 (mock + silicon-verified) & RP2350 MicroPython Host SDKs**](../host/) + **ECP5 Yosys synth** (`5 DP16KD`, `14,203 LUT4`, `2,966 FF`, `0` problems). |

---

## 2. Full Public Field Matrix (26 Repositories; Competitor Snapshot Dec 30, 2026)

| Entry | ★ | Lang / Flow | CI `gds` | Architecture / Core Idea | Key Competitive Differentiator |
|---|---:|---|---|---|---|
| **Chronos-6** *(this repo, `e9ec37f`)* | — | SV + Rust SSOT + Lean 4.38 | **Local ✅ Precheck/DRC/Ant/LVS** *(CI `test`/`docs`/`site`/`hw_freeze` ✅; `gds` running)* | **5× 32-bit zero-bubble direct-SRAM lanes** (`5× 256×32`, 40 Kbit, **`FIFO_DEPTH=16`**, **2-FF CDC**, **4-state Mealy `LUT16`**, **factored single-XOR MSB+refl CRC**, **autonomous Meta-Lane DMA**), **`58.47/94.40/146.67 MHz`** (`0` vios @ `17.2 ns`) | **39 Tier-1 Flagships (+73 Archive = 112, 30/30 semantic)**, **Zero-Host Meta-Lane GL Test 9 (`0c` jitter)**, **CellForge macro CRC32 `−36.75%` cells / `−30.33%` area**, **SuperOpt (`−21.1%` consts)**, **`tcpdump` ICMP+UDP `.pcap`**, **6/6 interop**, **436 dual-kernel Lean thms (`277/519 ms`)**, **48/48 SBY**, **689,152-check Atlas**, **2,500/2,500 fault stress**, **64/64 blind synth**, **103/103 mutants**, **real Rust WASM playground**, **ECP5 Yosys synth** *(no physical FPGA bench or demo video yet)* |
| **`josusanmartin/wirelingo`** | 45 | Verilog + OCaml + Lean 4 | ✅ | 3× 32-bit timing cores + `3× 256×32` SRAM | **#1 public leader:** 96 firmwares, browser **Signal Lab + 3D Die**, live single-core hot-swap (0 ps I²C / ≤100 ps UART), capture→synth Core 1, `wlcc` Lean 4 certs, 288 Lean theorems, 35 SBY, Hardcaml twin |
| **`kdp1965/ihp-um-janestreet-prism`** | 9 | Verilog | ✅ | PRISM state-table engine + **TinyQV RISC-V** on 8×4 | Verilog FSM → table bitstream (UART, SPI, I²C, CAN, 10BASE-T, USB host/device, SpaceWire, floppy, VGA); author wrote the official IHP SRAM walkthrough |
| **`AKLN0401/Nuntius`** | 8 | Verilog/Py | ✅ | 2× 60 MHz cycle-exact engines + SRAM | 50 protocol families, **drand-beacon post-freeze blind test** (Qi, HDMI-CEC, SD), Linux USB enum + OpenOCD JTAG, Metal2 cat artwork ("Sprint"), 3D web model |
| **`Henix212/Jane-Street-ASIC-Competition`** | 6 | Verilog/Py | ✅ | LUMEN-4: 32-word 16-bit sequencer | Compact sequencer (`iverilog` + cocotb + optional Yosys SAT) |
| **`pivotvlsi/jane_street_asic_protocol_emulator`** | 4 | Verilog | ✅ | 10-core 8-bit accumulator + `256×16` SRAM | High core count, narrow 8-bit datapath |
| **`Rishadd/protocol_emulator`** | 4 | Verilog/Py | ✅ | Multi-protocol programmable emulator | Passing `gds` CI |
| **`jlsviper/fipe`** | 4 | **Hardcaml (OCaml)** | — | Fault-injecting protocol emulator | Hardcaml + NRZI/stuffing/CRC1..16 + **planted-bug formal mutants** + CDC check + `equiv.sh` |
| **`MarcosAsh/protocol-emulator`** | 3 | **Hardcaml (OCaml)** | pages ✅ | 2× deadline-driven cores (`t`/`p`, `wait t+`) at 48 MHz | **On-chip timing-cert verifier kernel** (refuses unprovable firmware), drand + hash-sealed 14-protocol freeze test + 24 AI-invented exchanges, YouTube 7-min demo + live switching die viewer |
| **`ArkaKhorchidian/tt-protocol-emulator`** | 3 | Verilog/Py | cancelled | Polyglot: 3 PIO-like cores + HW line coder (6×4) | 1–32b CRC, USB/CAN stuffing, NRZI, Manchester; lockstep ref model |
| **`uoftasic/protocol-emulator`** | 3 | Verilog/Py | ✅ | University team submission | Passing `gds` CI |
| **`Het-Bhavsar/tessera`** | 2 | Verilog/Py | formal ✅ | 3 engines + counter + 16b LUT line coder + CRC | **Line Code Atlas** (139,808 formats tested), interactive explainer, FPGA + Pico2 bridge |
| **`mrnathanhumphrey-droid/protocol-emulator-asic`** | 2 | Verilog/Py | test ✅ | Resolve Research: 5 rated lanes on 1 engine (60 MHz) | **Real FPGA bench vs physical silicon:** blind signal naming (40/40), 2-way Ethernet ping through switch, USB keyboard on Windows, DShot600 ESC, Lean 4 bounds |
| **`TheSiliconForge/SiliconForge-Protocol-Emulator`** | 2 | SV | ✅ | 2 engines (`64×16` stores), pin router | 17 firmwares, clean team documentation |
| **`RISC-M/COMMS-M`** | 2 | Verilog/Py | ❌ | Dual-core TTA processor + custom asm | Transport-triggered architecture |
| **`danieltyukov/jane-street-protocol-emulator`** | 0 | Verilog/Py | ✅ | **Vernier:** 4 cores + **sub-cycle delay lines** (0.23 ns out / 0.41 ns in) | **Breakout technical concept:** sub-cycle edge placement, **2,190 planted-fault mutation tests**, real FPGA timing characterization of audio codec + 5 CAN controllers, 115 programs (82 post-freeze), browser die dive |
| **`dhruvauppaluri/Dhruva-Uppaluri-JaneStreetASIC`** | 0 | Verilog/Py | ✅ | **Splice:** 8 barrel lanes executing **64b state-graph records** (no CPU) | 102 programs in 63 families, 2 KB shared tape, browser playground + 94s demo |
| **`duydat291007/Janus`** | 0 | SV | ✅ | **Choreography ISA** (role reg: controller / peripheral / witness) | 9 protocols proven on RTL, FPGA Basys 3, MicroPython host driver, `KILL_TEST.md` |
| **`panda-aditya/duet`** | 0 | Verilog/Py | ✅ | **Choreography + "understudy"** failover mid-message | Unique concept: silent understudy finishes an I²C/Modbus message if a device dies mid-byte |
| **`tonyqiu123/origami`** | 0 | Verilog/Py | sweep ✅ | **Time-folded Verilog execution** (60 MHz → 256 ops/tick) | Runs unmodified open-source Verilog cores; SAT proof + dual Yosys/`slang` parsing |
| **`elementalcollision/tempo`** | 0 | Verilog/Py | test ✅ | 2 barrel threads, `TIME` as 32-bit operand (`outt`/`int`) | Clean xCORE-inspired ISA, strong `WRITEUP.md` + `AI_USAGE.md` |
| **`LURAYD/camaleon`** | 0 | Verilog/Py | ✅ | 32b micro-FSM (`512×32` SRAM) + 4 LUT waveform cells | 20 protocols incl. HDLC, LIN 2.x, SENT, MIL-STD-1553B, `LEARN` mode |
| **`kashif/jane-street-protocol-emulator`** | 0 | Verilog/Py | ✅ | 4 pin-owned tiles + elastic 192w bank pool (50 MHz) | Disjoint `owner_mask` HW check, clean physical signoff |
| **`SafwanKamal/jane-street-asic`** | 0 | Verilog/Py | — | AGG17 ECO2: 6-port N-to-M with RMII | Multi-port scheduling concept |

*(Also surveyed via GitHub search: `WilliamZhang20/protocol-emulator`, `Sameerakhatoon/Jane-Street-Protocol-Emulator-ASIC-Competition`, `smoothjazzchazz/THICotPCotDUIF`, `sulems6/metastable`, `OliverKlug/sophos-protocol-emulator`, `RafaelVVolkmer/wiremorph`, `Lincreased/tt-protoseq`.)*

---

## 3. Strategic Position of Chronos-6 (`phase11-chronos6-lean-forge-v1`)

The top 4 public designs to beat on judging criteria are **`wirelingo`**, **`Vernier`**, **`Nuntius`/`Splice`**, and **`MarcosAsh`/`Resolve`**.

### Where Chronos-6 Leads the Public Field
1. **Silicon Compute & SRAM Density:** **5 independent 32-bit zero-bubble direct-SRAM lanes (`5× 256×32` = 40 Kbit)** — more concurrent full-width lanes than `wirelingo` (3), `Vernier` (4), `Tessera` (3), `Nuntius` (2), and `MarcosAsh` (2) — with **`FIFO_DEPTH=16`**, **full 2-FF CDC sync on all 16 protocol inputs**, **4-state universal Mealy `LUT16`**, and **factored single-XOR MSB+reflected CRC** (`−36.75%` cells / `−30.33%` area, saving `−516` cells / `−4,115.66 µm²` chip-wide), closing locally at **`64.71%` core util**, **`2.430 m` WL**, **`0` DRC / `0` Ant / `0` KLayout / `0` LVS**, **`58.47 / 94.40 / 146.67 MHz`** (`0` vios @ `17.2 ns`), and **`103.1r / 90.0f ps`** typ `uio_out` skew (**~9× tighter** than Chronos-5.2).
2. **Unique Autonomous Self-Synthesis:** Only surveyed entry with an on-chip **Zero-Host Meta-Lane DMA (`XBAR dst=5,6,7 → chronos_host_spi.sv`)** where one lane autonomously measures an unknown wire, synthesizes fresh 32-bit microcode on-chip, rewrites a halted peer lane's SRAM, and hot-swaps **`T=12c → 20c`** with **`CS_N=1` forever and `0c` jitter** on peer lanes — proven formally (`meta_dma_iso.sby` `rIC3` + `Chronos.Machine.meta_hotswap_*`) **and on post-P&R gates (`GL Test 9`)**.
3. **End-to-End Multi-Engine Formal & Dual-Kernel Rigor:** **`436` audited Lean 4.38 theorems** (`CellForge`, `NCOProof`, `DatapathProofs`, `Machine`, `SuperOpt`, `Architecture`, `BranchingProtocol`, `112` FW certs; `0` forbidden axioms) **independently re-checked by two non-Lean kernels (`pluplu-clang` `277.1 ms` + `aitp` `518.5 ms`)** + **`18/18` SBY suites (`48/48` tasks**, incl. symbolic `isa_rtl_miter`, `chip_top_formal`, `meta_dma_iso`) + **`8/8` module EQY** + **`689,152`-check 4-state Atlas** (`4.9×` larger than `Tessera`'s 139,808) + **`103/103` (`100.0%`) mutation tests** + **`2,500/2,500` fault stress** + **`9/9` post-P&R GL sim (`0.946 s`)** + **Apple `/usr/sbin/tcpdump` decode of raw Manchester `.pcap` frames (`ICMP` + `UDP`)**.
4. **Verification Velocity & Interactive Reproducibility:** **`5.42 s` warm / `251.02 s` cold** across all 15 `verify_fast.sh` gates (`2.22×` parallelism), **`0.120 s`** for `30/30` compliance (`112` FWs), **`0.383 s`** for `64/64` blind synth seeds, **`1.024M`c** Verilator↔Rust-FFI fuzz (`0` mismatches), and a **zero-install real Rust `wasm32-unknown-unknown` browser playground** (`122,484 B`, live 4-state `LUT16`).

### Honest Remaining Gaps vs. Top Public Competitors
1. **No physical FPGA / RP2350 / real-wire bench run yet:** `Resolve` (2-way Ethernet ping through switch, Windows USB keyboard, DShot600 ESC), `Vernier` (real audio codec + 5 CAN controllers), `Nuntius` (Linux USB enum + OpenOCD JTAG), and `Janus`/`Tessera` have physical bench demos; Chronos-6 has **ECP5 Yosys synthesis (`0` problems)** + **digital `tcpdump` `.pcap` decode** + **Verilated RTL/GL**, but no physical hardware capture yet.
2. **Cloud CI `gds` runtime:** Local 5-metal signoff + KLayout DRC (`182.87 s`) + Netgen LVS (`36,513 / 36,307`) + TT Precheck all **PASS**; GitHub Actions `test`/`docs`/`site`/`hw_freeze` are all **✅** for `phase11-chronos6-lean-forge-v1`, while Cloud CI `gds` is still running (`phase10` `gds` hit GitHub Actions' `6h` timeout).
3. **Integer-cycle edge granularity & `58.47 MHz` slow-corner vs. `60 MHz` nominal:** Edges align to `clk` (no sub-cycle delay lines like `Vernier`'s `0.23 ns` out / `0.41 ns` in). Typical silicon (`94.40 MHz`) has `+34.40 MHz` margin for `60 MHz`, while worst-case SS `1.08 V / 125 °C` closes `58.47 MHz` (`17.2 ns` / `58.14 MHz` zero-vio signoff; `48/50 MHz` protocols close across all 3 corners).
4. **Mutation & post-P&R equivalence scope:** `103/103` (`100.0%`) mutation tests across SBY/VL/timing/full-lane/Lean (smaller count than `Vernier`'s `2,190` planted-fault tests). Flat full-chip Yosys `equiv_induct` timed out (`150 s`) on the renamed post-P&R netlist; RTL↔gate coverage rests on `8/8` module EQY + `9/9` post-P&R GL sim + Netgen LVS.
5. **Non-shared `256`-word per-lane SRAM, Tier-2 archive scaling & submission polish:** Fixed `256×32` per lane (no elastic/shared pool like `kashif`/`Splice`), several Tier-2 archive demos use scaled dividers (disclosed in [`protocol_portfolio.md`](protocol_portfolio.md)), `drand #6776025` dates to the Chronos-5.1 freeze (not re-run on Chronos-6), no demo video yet (unlike `Splice` 94 s / `MarcosAsh` 7 min), and `author`/`discord` remain placeholders in [`info.yaml`](../info.yaml).

### Completed Phase 6–11 Milestones *(All Prior Wave 2 Items Closed)*
- **`phase6-moonshots-v1`–`phase8-undisputed-v1`:** Post-freeze portfolio expansion, blind capture→infer→synth→hot-swap, mutation suite, `drand` blind challenge, interactive browser playground, C99 + RP2350 Host SDKs, 3-corner `ps`-exact skew.
- **`phase9-chronos51-v1`:** `FIFO_DEPTH=16`, full 2-FF CDC sync on all 16 protocol inputs, native reflected HW CRC (`0xA001`), real Rust WASM playground, ECP5 Yosys synth, `103/103` mutants.
- **`phase10-architecture-formal-v1`:** `ALLOW_SIMUL_FULL_PUSH(0)` cutting SRAM→FIFO critical path (`59.76/96.94/150.98 MHz` @ `17.0 ns`), `45/45` SBY (`isa_rtl_miter`, `chip_top_formal`), `tcpdump` `.pcap` decode (ICMP+UDP), two-tier portfolio framing.
- **`phase11-chronos6-lean-forge-v1` *(current)*:** Factored single-XOR `chronos_crc32.sv` (`−36.75%` cells / `−30.33%` area), 4-state universal Mealy `LUT16`, zero-host autonomous Meta-Lane DMA (`GL Test 9`, `0c` jitter), `CellForge` + `NCOProof` + `Machine` + `SuperOpt` (`436` dual-kernel Lean 4 thms), `48/48` SBY, `689,152`-check Atlas, `39` Flagships + `73` Archive (`30/30` compliance), `58.47/94.40/146.67 MHz` (`0` vios @ `17.2 ns`, `9×` tighter `uio_out` skew).
