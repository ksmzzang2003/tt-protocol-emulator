# Chronos-5.2 (`tt_um_chronos`) — Formally Verified Protocol Emulator ASIC

[![gds](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/gds.yaml/badge.svg?branch=cmos5l)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/gds.yaml)
[![test](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/test.yaml/badge.svg?branch=cmos5l)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/test.yaml)
[![docs](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/docs.yaml/badge.svg?branch=cmos5l)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/docs.yaml)
[![Hardware Freeze Check](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/hw_freeze.yaml/badge.svg?branch=cmos5l)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/hw_freeze.yaml)

> **Judges: Start Here (60-Second Verification)**
> - **Live Interactive Playground (35 Flagships + 73 Archive, Real Rust WASM Sim + 3-Corner Skew):** https://ksmzzang2003.github.io/tt-protocol-emulator/playground/
> - **Live 3D GDS Viewer (signed-off silicon):** https://ksmzzang2003.github.io/tt-protocol-emulator/
> - **One-command verification:** `./scripts/check_hardware_freeze.sh && ./scripts/verify_fast.sh`
> - **Technical Writeup:** [`WRITEUP.md`](WRITEUP.md) · **Physical Limits & Honest Proof Boundary:** [`docs/physical_limits.md`](docs/physical_limits.md)

**Tiny Tapeout × Jane Street Protocol Emulator ASIC Competition**  
**Target Process:** IHP 130 nm CMOS5L (`ihp-sg13cmos5l`, 5-metal stack; signal routing `Metal2..Metal4`)  
**Allocation:** `8×4` Tiny Tapeout tiles (`1,724.16 × 710.64 µm`, `1.225 mm²` die)  
**Status:** **Signed off & Hardware-Frozen** (**`phase10-architecture-formal-v1`**, `5L_256x32_F16_2FF_REFL`) — **`59.76 / 96.94 / 150.98 MHz` Post-RCX** (`0` setup/hold vios @ `17.0 ns` / `58.82 MHz`) · **17/17 silicon SHA-256 frozen** · **`35` Tier-1 Full-Fidelity Flagships** *(+`73` Tier-2 post-freeze archive demos)* · **`FIFO_DEPTH=16`** · **Full 2-FF CDC Sync** · **Hardware Reflected CRC (`0xA001`)** · **`tcpdump`-verified `.pcap` (ICMP+UDP)** · **`359` Dual-Kernel Lean 4 Theorems** · **`45/45` SBY Formal Tasks (`17/17` suites, incl. symbolic ISA miter & full-chip top)** · **`427,008`-check Atlas Proof** · **`2,500/2,500` Fault Stress** · **`103/103` Mutants** · **8/8 Post-P&R GL Sim (`0.851 s`)** · **Real Rust WASM Playground** · **ECP5 Yosys Synth** *(synth only — no physical FPGA/RP2350 bench run yet)*

![Chronos-5 8x4 GDSII Layout](docs/chronos5_gds_layout.png)

---

## Architecture at a Glance

```mermaid
flowchart LR
    HOST["Host MCU / RP2350 (SPI Mode 0)"] -->|"CS_N / SCK / MOSI"| SPI["chronos_host_spi (2/3-FF sync, CSRs, DMA)"]
    SPI -->|"MISO / IRQ_N"| HOST
    SPI -->|"Gated WE/RE (!run_mask)"| L0["Lane 0 + 256x32 SRAM + FIFO16"]
    SPI --> L1["Lane 1 + 256x32 SRAM + FIFO16"]
    SPI --> L2["Lane 2 + 256x32 SRAM + FIFO16"]
    SPI --> L3["Lane 3 + 256x32 SRAM + FIFO16"]
    SPI --> L4["Lane 4 + 256x32 SRAM + FIFO16"]
    L0 <--> XB["chronos_xbar (8b Events + 16b Mailbox)"]
    L1 <--> XB
    L2 <--> XB
    L3 <--> XB
    L4 <--> XB
    L0 & L1 & L2 & L3 & L4 <--> PM["chronos_pin_matrix (Full 2-FF Sync, Registered FFs, Global OD Clamp, 24-pin Reclaim)"]
    PM <-->|"ui[7:0], uo[7:0], uio[7:0]"| PINS["24 Tiny Tapeout Digital Pads"]
```

---

## Final Signed-Off Results (`Chronos-5.2`, `5L_256x32_F16_2FF_REFL`)

| Gate / Metric | Result | Details |
|---|---|---|
| **Architecture** | **5 concurrent deterministic lanes** | 32-bit orthogonal ISA, **`FIFO_DEPTH=16`** TX/RX FIFOs (`ALLOW_SIMUL_FULL_PUSH(0)` cuts SRAM→FIFO critical path), **full 2-FF CDC-safe sync on all 16 protocol inputs**, 16-bit inter-lane crossbar, 32-bit **MSB + reflected** GF(2) CRC, 16-bit Line-Code LUT + sticky RLC, 16-bit fractional NCO, HW open-drain safety, 24-pin `CSR_PIN_RECLAIM` |
| **On-Chip Instruction SRAM** | **40 Kbit (5 KiB)** | `5 × RM_IHPSG13_1P_256x32_c2_bm_bist` (`247,442.5 µm²`, `1,280 × 32-bit` instructions) |
| **Active Stdcells / Utilization** | **36,317 cells / `64.03%` core** | `526,094 µm²` stdcells (`54.76%` stdcell util), `3,912` FFs, `291` antenna cells (`49` DRT diodes) |
| **Post-RCX 3-Corner $f_{\max}$** | **`59.76` / `96.94` / `150.98 MHz`** | Slow `1.08V/125°C`: `+0.265 ns` setup / `+0.286 ns` hold · Typ `1.20V/25°C`: `+6.684 ns` / `+0.143 ns` · Fast `1.32V/-40°C`: `+10.377 ns` / `+0.052 ns` (@ `17.0 ns` / `58.82 MHz` zero-vio signoff; `+36.94 MHz` margin for 60 MHz typ) |
| **Clock Skew & Pin-to-Pin Output Skew** | **`487.3 ps` typ clk skew (`-45%`)** | Registered output FFs @ `0.039 pF`: `uio_out` `948.7r / 838.0f ps` typ; `all_24_outputs`: `1,006.4r / 894.9f ps` typ ([`pin_timing_3corner.json`](docs/results/pin_timing_3corner.json)) |
| **Wirelength / Vias / Power** | **`2.475 m` / `291,356` / `19.84 mW`** | `-8.8%` WL & `-8.2%` vias vs Chronos-5.1; power `15.75` slow / `19.84` typ / `24.68` fast mW |
| **OpenROAD DRT DRC & Antenna** | **0 DRC / 0 Antenna** | `0` DRC across final signoff, `0` net / `0` pin antenna violations |
| **KLayout `ihp-sg13cmos5l.drc` & TT Precheck** | **PASS (0 errors)** | `main` table (`199.53 s`), zero-area (`0`), forbidden layers (`0`), prBoundary & pin checks all ✅ |
| **Netgen LVS** | **PASS (0 errors)** | `36,326 == 36,326` devices, `36,206 == 36,206` nets, circuits match uniquely |
| **Post-P&R Gate-Level Simulation** | **8/8 PASS (`0.851 s`)** | Native ARM64 Verilator 5.055 on `tt_submission/tt_um_chronos.v` (`109,728` cycles, `128.87 kcycles/s`) incl. **Live Hot-Swap (`822/603/1004` edges, 0c jitter)**, **Trap Hi-Z**, & **5-Lane Real-Protocol Zoo** |
| **Protocol Portfolio (Two-Tier)** | **`35` Flagships + `73` Archive** | **Tier 1:** 35 full-fidelity, real-rate flagships (26 protocols/architectures) · **Tier 2:** 73 compact post-freeze flexibility demos (scaled dividers disclosed) · **`29/29` semantic BFM suites (`0` edge-only)** · **`tcpdump` `.pcap` decode (ICMP+UDP, 0 bad cksum)** |
| **Formal Proofs & Verification** | **100% GREEN** | Lean 4.38 (**`359` audited thms**, `pluplu-clang` + `aitp`, `0` forbidden axioms), **`45/45` SBY tasks (`17/17` suites**, `rIC3`/`bitwuzla`, incl. `isa_rtl_miter` & `chip_top_formal`), **`6/6` multi-layer interop**, **`427,008`-check Line/CRC Atlas**, **`2,500/2,500` fault stress**, **`103/103` mutants (`100.0%`)**, CDC audit **PASS**, live `drand` round **`#6776025`** (**`16/16` novel**) |
| **Toolchain, Playground & FPGA** | **ALL GREEN** | **`chronos_synth`** (`64/64` seeds: `32` clean + `32` `±1c` jittered, single-burst FIFO16, zero `3*T` cheat), **`chronos_dsl`** (`6/6` `.cdsl`), [**Real Rust WASM Browser Playground**](docs/playground/index.html), [**ECP5/Artix-7 FPGA Package**](fpga/) (Yosys `synth_ecp5 -abc9`: `5 DP16KD`, `13,827 LUT4`, `2,874 FF`, `0` problems — *synth only, no physical bench run yet*), [**Silicon-Verified C99 & MicroPython SDKs**](host/), [`WRITEUP.md`](WRITEUP.md), [`AI_USAGE.md`](AI_USAGE.md) |

Raw machine-readable signoff reports live in [`docs/results/`](docs/results/).

---

## Development Process & Milestones

| Tag | Phase | Key Deliverables & Docs |
|---|---|---|
| [`golden-rtl-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/golden-rtl-v1) | **Phase 0–2:** Exploration, SSOT ISA, Golden RTL & Formal Proofs | [`pdk_sram_summary.md`](docs/pdk_sram_summary.md) · [`ppa_pareto_report.md`](docs/ppa_pareto_report.md) · [`isa_reference.md`](docs/isa_reference.md) |
| [`phase3-compliance-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/phase3-compliance-v1) | **Phase 3:** Protocol Firmware Portfolio & Compliance BFMs | [`protocol_portfolio.md`](docs/protocol_portfolio.md) (21 → 23 firmwares, Verilator BFM suites, Lean 4 timing certs) |
| [`phase4-ppa-opt-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/phase4-ppa-opt-v1) | **Phase 4:** Async `RESET_B`, PPA Optimization & Competitor Benchmark | [`phase4_ppa_optimization.md`](docs/phase4_ppa_optimization.md) · [`competitive_benchmark.md`](docs/competitive_benchmark.md) |
| [`phase5-gds-signoff-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/phase5-gds-signoff-v1) | **Phase 5:** 5-Metal `ihp-sg13cmos5l` GDS Signoff, Precheck & GL Sim | [`phase5_signoff_report.md`](docs/phase5_signoff_report.md) · [`architecture_spec.md`](docs/architecture_spec.md) · [`docs/results/`](docs/results/) |
| [`phase6-moonshots-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/phase6-moonshots-v1) | **Phase 6:** 6-Moonshot Certified Campaign on Frozen Silicon | [`WRITEUP.md`](WRITEUP.md) · [`docs/mutation_testing.md`](docs/mutation_testing.md) · [`docs/blind_challenge.md`](docs/blind_challenge.md) |
| [`phase7-grandslam-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/phase7-grandslam-v1) | **Phase 7:** 105 FWs, 220 Lean Thms, Atlas Proof, 2,500-Fault Stress, Cloud CI & SDKs | [`docs/fault_stress_report.md`](docs/fault_stress_report.md) · [`docs/results/atlas_proof_report.json`](docs/results/atlas_proof_report.json) |
| [`phase8-undisputed-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/phase8-undisputed-v1) | **Phase 8:** 108 FWs (0 edge-only, RMII 100M, USB-FS 12M, Auto I²C), 333 Lean Thms, 41 SBY Tasks, 3-Corner `ps`-Exact Skew & Live `/playground/` | [`docs/physical_limits.md`](docs/physical_limits.md) · [Live Playground](https://ksmzzang2003.github.io/tt-protocol-emulator/playground/) |
| `phase9-chronos51-v1` | **Phase 9 (Unified Chronos-5.1):** `FIFO_DEPTH=16`, Full 2-FF CDC Sync, Reflected HW CRC (`0xA001`), `57.59/94.28/147.03 MHz`, 108 FWs, 359 Lean Thms, 41/41 SBY, 103/103 Mutants, Real WASM, ECP5 Synth | [`docs/results/fpga_synth_report.txt`](docs/results/fpga_synth_report.txt) |
| **`phase10-architecture-formal-v1`** | **Phase 10 (Chronos-5.2 Architecture & Formal Closure):** Cut SRAM→FIFO critical path (**`59.76/96.94/150.98 MHz`**, `0` vios @ `17.0 ns`, `-45%` clk skew, `-8.8%` WL), **`45/45` SBY** (symbolic ISA-to-RTL miter + full-chip `tt_um_chronos`), **`tcpdump` raw Manchester `.pcap` decode (ICMP+UDP)**, **two-tier `35` Flagships + `73` Archive** | [`docs/results/metrics.json`](docs/results/metrics.json) · [`docs/results/external_wire_verify.json`](docs/results/external_wire_verify.json) · [`docs/protocol_portfolio.md`](docs/protocol_portfolio.md) |

---

## Repository Structure

```text
src/            SystemVerilog RTL, LibreLane config.json, chronos.sdc, tracks.info, pdn_cfg.tcl
crates/         Rust SSOT workspace (isa_spec, chronos_asm, chronos_golden, chronos_fw, chronos_synth, chronos_dsl, chronos_wasm)
firmware/       108 protocol firmware programs (*.asm)
formal/         Lean 4.38 proofs (359 audited thms), 17 SymbiYosys suites (45 tasks, rIC3/bitwuzla) & wrappers, EQY specs
fpga/           Turnkey ECP5 / Artix-7 top-level wrapper, BRAM replacement & pin constraints
host/           Silicon-verified C99 single-header (chronos_host.h) & RP2350 MicroPython SDKs
sim/            Native ARM64 Verilator FFI harness, chip sim, 29-suite compliance BFMs, interop, fault stress & synth bench
tb/             Post-P&R Verilator gate-level testbench (tb_gl.cpp)
test/           Tiny Tapeout cocotb CI testbench & behavioral IHP 256x32 SRAM models
scripts/        Local Nix LibreLane hardening, GL sim, Lean checker, SBY/mutation/CDC/skew/FPGA helpers
docs/           Writeup, physical limits, protocol portfolio, GDS render, WASM playground & docs/results/
```

---

## Reproducing Locally

```bash
# 1. Verify frozen Chronos-5.2 silicon hashes + full fast formal/sim loop
./scripts/check_hardware_freeze.sh && ./scripts/verify_fast.sh

# 2. Full suites: interop + external tcpdump, noisy blind synth, Atlas, fault stress, 103 mutants, CDC, ECP5 synth
cargo run --release -p chronos_sim --bin chronos_interop && ./scripts/verify_external_wire.sh
cargo run --release -p chronos_sim --bin chronos_synth_bench -- --seeds 64
./scripts/run_atlas_proof.sh
cargo run --release -p chronos_sim --bin chronos_fault_stress
./scripts/mutation_test.sh
python3 scripts/cdc_check.py
./scripts/synth_fpga_check.sh

# 3. Post-P&R gate-level simulation + silicon-verified Host SDK
make sim-gl && ./scripts/test_host_sdk_silicon.sh
```

*Tiny Tapeout datasheet:* [`docs/info.md`](docs/info.md)
