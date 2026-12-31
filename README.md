# Chronos-5 (`tt_um_chronos`) — Formally Verified Protocol Emulator ASIC

[![gds](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/gds.yaml/badge.svg?branch=cmos5l)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/gds.yaml)
[![test](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/test.yaml/badge.svg?branch=cmos5l)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/test.yaml)
[![docs](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/docs.yaml/badge.svg?branch=cmos5l)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/docs.yaml)
[![Hardware Freeze Check](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/hw_freeze.yaml/badge.svg?branch=cmos5l)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/hw_freeze.yaml)

> **Judges: Start Here (60-Second Verification)**
> - **Live Interactive Playground (108 FWs + JS Sim + 3-Corner Skew):** https://ksmzzang2003.github.io/tt-protocol-emulator/playground/
> - **Live 3D GDS Viewer (actual signed-off silicon):** https://ksmzzang2003.github.io/tt-protocol-emulator/
> - **One-command verification:** `./scripts/check_hardware_freeze.sh && ./scripts/verify_fast.sh`
> - **Technical Writeup:** [`WRITEUP.md`](WRITEUP.md) · **Physical Limits & Honest Proof Boundary:** [`docs/physical_limits.md`](docs/physical_limits.md)

**Tiny Tapeout × Jane Street Protocol Emulator ASIC Competition**  
**Target Process:** IHP 130 nm CMOS5L (`ihp-sg13cmos5l`, 5-metal stack; signal routing `Metal2..Metal4`)  
**Allocation:** `8×4` Tiny Tapeout tiles (`1,724.16 × 710.64 µm`, `1.225 mm²` die)  
**Status:** **Signed off, Cloud CI ALL GREEN & Hardware-Frozen** (`phase8-undisputed-v1`) — 17/17 silicon SHA-256 frozen · **108 Firmwares (`85` post-freeze, `0` RTL edits, `0` edge-only BFM checks)** · **`333` Dual-Kernel Lean 4 Theorems** · **`41/41` SBY Formal Tasks** · **3-Corner `ps`-Exact Pin Skew** · **Silicon-Verified C99 & MicroPython SDKs**

![Chronos-5 8x4 GDSII Layout](docs/chronos5_gds_layout.png)

---

## Architecture at a Glance

```mermaid
flowchart LR
    HOST["Host MCU / RP2350 (SPI Mode 0)"] -->|"CS_N / SCK / MOSI"| SPI["chronos_host_spi (2/3-FF sync, CSRs, DMA)"]
    SPI -->|"MISO / IRQ_N"| HOST
    SPI -->|"Gated WE/RE (!run_mask)"| L0["Lane 0 + 256x32 SRAM"]
    SPI --> L1["Lane 1 + 256x32 SRAM"]
    SPI --> L2["Lane 2 + 256x32 SRAM"]
    SPI --> L3["Lane 3 + 256x32 SRAM"]
    SPI --> L4["Lane 4 + 256x32 SRAM"]
    L0 <--> XB["chronos_xbar (8b Events + 16b Mailbox)"]
    L1 <--> XB
    L2 <--> XB
    L3 <--> XB
    L4 <--> XB
    L0 & L1 & L2 & L3 & L4 <--> PM["chronos_pin_matrix (Registered FFs, Global OD Clamp, 24-pin Reclaim)"]
    PM <-->|"ui[7:0], uo[7:0], uio[7:0]"| PINS["24 Tiny Tapeout Digital Pads"]
```

---

## Final Signed-Off Results (`Chronos-5`, `5L_256x32_F8`)

| Gate / Metric | Result | Details |
|---|---|---|
| **Architecture** | **5 concurrent deterministic lanes** | 32-bit orthogonal ISA, 8-deep TX/RX FIFOs, 16-bit inter-lane crossbar, 32-bit programmable GF(2) CRC, 16-bit Line-Code LUT + sticky RLC, 16-bit fractional NCO, HW open-drain safety, 24-pin `CSR_PIN_RECLAIM` |
| **On-Chip Instruction SRAM** | **40 Kbit (5 KiB)** | `5 × RM_IHPSG13_1P_256x32_c2_bm_bist` (`247,442.5 µm²`, `1,280 × 32-bit` instructions) |
| **Active Stdcells / Utilization** | **31,507 cells / `56.37%` core** | `433,553 µm²` stdcells (`45.13%` non-macro util), `3,221` FFs, `60,020` fill cells |
| **Post-RCX 3-Corner `F_max` & Skew** | **`54.57` / `88.30` / `135.99 MHz`** | Power `10.95` / `13.80` / `17.21 mW` · Clk skew `580.4 / 537.7 / 519.7 ps` (setup) · All-24 output skew @ 39 fF: **`306.4 / 284.2 / 298.0 ps`** rise ([`physical_limits.md`](docs/physical_limits.md)) |
| **Wirelength / Vias** | **`2.344 m` / `256,351` vias** | OpenROAD post-RCX extraction (`nom_typ_1p20V_25C`: `32.1 µW` leakage) |
| **DRC / Antenna / LVS / Precheck** | **0 / 0 / 0 / PASS** | OpenROAD DRT DRC `0`, KLayout `ihp-sg13cmos5l.drc` `0`, Antenna `0`, Netgen LVS `31,516 == 31,516` devs & `31,300 == 31,300` nets |
| **Post-P&R Gate-Level Simulation** | **8/8 PASS (`0.739 s`)** | Native ARM64 Verilator 5.055 on `tt_submission/tt_um_chronos.v` (`109,728` cycles) incl. **Live Hot-Swap (0c jitter)**, **Trap Hi-Z**, & **5-Lane Real-Protocol Zoo** |
| **Formal Proofs & Verification** | **100% GREEN** | Lean 4.38 (**`333` audited thms**, `pluplu-clang` **`272.0 ms`** + `aitp` **`562.8 ms`**, `69,265` decls, 0 forbidden axioms), **`41/41` SBY tasks** (`rIC3`/`bitwuzla`), `6/6 + 2` EQY, **`29/29` BFM suites (`108` FWs, `0` edge-only)**, **Atlas Proof**, **`2,500/2,500` fault stress**, **`63/63` mutants (`100.0%`)**, CDC audit **PASS**, live `drand` round `#6773764` **PASS** |
| **Live Demos, SDKs & Cloud CI** | **ALL GREEN** | [**Live Browser Playground**](https://ksmzzang2003.github.io/tt-protocol-emulator/playground/) · [**Live 3D GDS Viewer**](https://ksmzzang2003.github.io/tt-protocol-emulator/) · [**Silicon-Verified C99 & MicroPython SDKs**](host/) · Official TT Cloud CI **4/4** (`gds` ✅ `gl_test` ✅ `precheck` ✅ `viewer` ✅) |

### What Is Proved vs. Not Proved (Summary)
- **Proved:** `333` Lean 4.38 theorems (dual-checked by `pluplu-clang` + `aitp`, 0 forbidden axioms) + **`41/41` SBY tasks** on frozen `src/*.sv` + `6/6 + 2` EQY + `0` DRC/Ant/LVS.
- **Verified (Sim):** `29/29` BFM suites (**`108` FWs, `0` edge-only checks**), `8/8` GL tests, `64/64` blind synth, `2,500/2,500` fault stress, `63/63` mutants.
- **Not Done / Caveats (Explicit):** No physical FPGA bench capture or live wire Ethernet/USB test yet; protocol input pins use a 1-FF sync stage (Host SPI uses 2/3-FF); 60 MHz baseline suite relies on TT 25 °C (`88.30 MHz`), while 48/50 MHz protocols (USB-LS/FS, RMII 100M) close SS 125 °C (`54.57 MHz`). Full details: [`docs/physical_limits.md`](docs/physical_limits.md).

---

## Development Process & Milestones

| Tag | Phase | Key Deliverables & Docs |
|---|---|---|
| [`golden-rtl-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/golden-rtl-v1) | **Phase 0–2:** Exploration, SSOT ISA, Golden RTL & Formal Proofs | [`pdk_sram_summary.md`](docs/pdk_sram_summary.md) · [`ppa_pareto_report.md`](docs/ppa_pareto_report.md) · [`isa_reference.md`](docs/isa_reference.md) |
| [`phase3-compliance-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/phase3-compliance-v1) | **Phase 3:** Protocol Firmware Portfolio & Compliance BFMs | [`protocol_portfolio.md`](docs/protocol_portfolio.md) |
| [`phase4-ppa-opt-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/phase4-ppa-opt-v1) | **Phase 4:** Async `RESET_B`, PPA Optimization & Competitor Benchmark | [`phase4_ppa_optimization.md`](docs/phase4_ppa_optimization.md) · [`competitive_benchmark.md`](docs/competitive_benchmark.md) |
| [`phase5-gds-signoff-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/phase5-gds-signoff-v1) | **Phase 5:** 5-Metal `ihp-sg13cmos5l` GDS Signoff, Precheck & GL Sim | [`phase5_signoff_report.md`](docs/phase5_signoff_report.md) · [`architecture_spec.md`](docs/architecture_spec.md) · [`docs/results/`](docs/results/) |
| `phase6-moonshots-v1` | **Phase 6:** 6-Moonshot Certified Campaign on Frozen Silicon | [`WRITEUP.md`](WRITEUP.md) · [`docs/mutation_testing.md`](docs/mutation_testing.md) · [`docs/blind_challenge.md`](docs/blind_challenge.md) |
| `phase7-grandslam-v1` | **Phase 7:** 105 FWs, 220 Lean Thms, Atlas Proof, 2,500-Fault Stress, Cloud CI & SDKs | [`docs/fault_stress_report.md`](docs/fault_stress_report.md) · [`docs/results/atlas_proof_report.json`](docs/results/atlas_proof_report.json) |
| `phase8-undisputed-v1` | **Phase 8:** 108 FWs (0 edge-only, RMII 100M, USB-FS 12M, Auto I²C), **333 Lean Thms**, **41 SBY Tasks**, 3-Corner `ps`-Exact Skew & Live `/playground/` | [`docs/physical_limits.md`](docs/physical_limits.md) · [Live Playground](https://ksmzzang2003.github.io/tt-protocol-emulator/playground/) |

---

## Reproducing Locally

```bash
./scripts/check_hardware_freeze.sh      # 17/17 frozen silicon SHA-256
make verify-all                         # 15/15 parallel cached gates (~1s warm, ~39s cold)
make sim-gl                             # Post-P&R Verilator gate-level simulation
./scripts/extract_3corner_skew.sh       # 3-corner ps-exact pin timing & skew JSON
./scripts/harden_local.sh all           # Full local LibreLane 5-metal GDS signoff
```
