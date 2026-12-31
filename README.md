# Chronos-6 (`tt_um_chronos`) — Formally Verified Self-Synthesizing Protocol Emulator ASIC

[![gds](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/gds.yaml/badge.svg?branch=cmos5l)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/gds.yaml)
[![test](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/test.yaml/badge.svg?branch=cmos5l)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/test.yaml)
[![docs](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/docs.yaml/badge.svg?branch=cmos5l)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/docs.yaml)
[![Hardware Freeze Check](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/hw_freeze.yaml/badge.svg?branch=cmos5l)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/hw_freeze.yaml)

> **Judges: Start Here (60-Second Verification)**
> - **Live Interactive Playground (39 Flagships + 73 Archive = 112 FWs, Real Rust WASM + 4-State Mealy + 3-Corner Skew):** https://ksmzzang2003.github.io/tt-protocol-emulator/playground/
> - **Live 3D GDS Viewer (signed-off silicon):** https://ksmzzang2003.github.io/tt-protocol-emulator/
> - **One-command verification:** `./scripts/check_hardware_freeze.sh && ./scripts/verify_fast.sh`
> - **Technical Writeup:** [`WRITEUP.md`](WRITEUP.md) · **Physical Limits & Honest Proof Boundary:** [`docs/physical_limits.md`](docs/physical_limits.md)

**Tiny Tapeout × Jane Street Protocol Emulator ASIC Competition**  
**Target Process:** IHP 130 nm CMOS5L (`ihp-sg13cmos5l`, 5-metal stack; signal routing `Metal2..Metal4`)  
**Allocation:** `8×4` Tiny Tapeout tiles (`1,724.16 × 710.64 µm`, `1.225 mm²` die)  
**Status:** **Signed off & Hardware-Frozen** (**`phase11-chronos6-lean-forge-v1`**, `5L_256x32_F16_2FF_REFL_M4_META`) — **`58.47 / 94.40 / 146.67 MHz` Post-RCX** (`0` setup/hold vios @ `17.2 ns` / `58.14 MHz`) · **17/17 silicon SHA-256 frozen** · **`39` Tier-1 Flagships** *(+`73` Tier-2 archive = `112` FWs)* · **4-State Mealy `LUT16`** · **Zero-Host Autonomous Meta-Lane DMA (`GL Test 9`, `0c` jitter)** · **Lean-Proven Factored CRC32 (`−36.75%` cells / `−30.33%` area)** · **`436` Dual-Kernel Lean 4 Theorems (`277 ms` / `519 ms`)** · **`48/48` SBY Tasks (`18/18` suites)** · **`689,152`-check Atlas** · **`2,500/2,500` Fault Stress** · **`103/103` Mutants** · **9/9 Post-P&R GL Sim (`0.946 s`)** · **`tcpdump` `.pcap` (ICMP+UDP)** · **Real Rust WASM Playground** · **ECP5 Yosys Synth** *(synth only — no physical FPGA/RP2350 bench run yet)*

![Chronos-5 8x4 GDSII Layout](docs/chronos5_gds_layout.png)

---

## Architecture at a Glance

```mermaid
flowchart LR
    HOST["Host MCU / RP2350 (SPI Mode 0)"] -->|"CS_N / SCK / MOSI"| SPI["chronos_host_spi (2/3-FF sync, CSRs, DMA + Meta-Lane)"]
    SPI -->|"MISO / IRQ_N"| HOST
    SPI -->|"Gated WE/RE (!run_mask)"| L0["Lane 0 + 256x32 SRAM + FIFO16 + Mealy4"]
    SPI --> L1["Lane 1 + 256x32 SRAM + FIFO16 + Mealy4"]
    SPI --> L2["Lane 2 + 256x32 SRAM + FIFO16 + Mealy4"]
    SPI --> L3["Lane 3 + 256x32 SRAM + FIFO16 + Mealy4"]
    SPI --> L4["Lane 4 + 256x32 SRAM + FIFO16 + Mealy4"]
    L0 <--> XB["chronos_xbar (8b Events + 16b Mailbox)"]
    L1 <--> XB
    L2 <--> XB
    L3 <--> XB
    L4 <--> XB
    XB -->|"dst = 5, 6, 7 (CS_N=1)"| SPI
    L0 & L1 & L2 & L3 & L4 <--> PM["chronos_pin_matrix (2-FF CDC Sync, OD Clamp, 24-Pin Reclaim)"]
```

---

## Final Signed-Off Results (`Chronos-6`, `5L_256x32_F16_2FF_REFL_M4_META`)

| Metric | Value | Notes |
|---|---|---|
| **Stdcells / SRAM Macros / DFFs** | **`36,504` / `5` / `4,004`** | Only `+187` stdcells vs Chronos-5.2 after adding 4-state Mealy `LUT16` + Meta-Lane DMA (offset by factored CRC32 saving `−516` cells chip-wide) |
| **Core Utilization** | **`64.71%`** (`55.62%` stdcell) | `1,225,260 µm²` die (`1.225 mm²`), `377` antenna cells (`85` DRT diodes) |
| **Post-RCX 3-Corner $f_{\max}$** | **`58.47` / `94.40` / `146.67 MHz`** | Slow `1.08V/125°C`: `+0.098 ns` setup / `+0.322 ns` hold · Typ `1.20V/25°C`: `+6.606 ns` / `+0.173 ns` · Fast `1.32V/-40°C`: `+10.382 ns` / `+0.081 ns` (@ `17.2 ns` / `58.14 MHz` zero-vio signoff; `+34.40 MHz` margin for 60 MHz typ) |
| **Wirelength / Vias / Power** | **`2.430 m` / `293,306` / `20.01 mW`** | `−45 mm` WL vs Chronos-5.2; power `15.89` slow / `20.01` typ / `24.88` fast mW (`24.1 µW` typ leakage) |
| **Clock & Output Pin Skew** | **`456.6 ps` clk / `103.1r, 90.0f ps` `uio`** | **9× tighter `uio_out` skew** vs Chronos-5.2 (`90.7r/76.2f` slow, `103.1r/90.0f` typ, `105.3r/99.9f` fast @ `39 fF`); `all_24_outputs`: `644.2r/607.8f`, `496.8r/469.1f`, `408.1r/393.2f ps` |
| **Physical Signoff** | **`0` DRC / `0` Ant / `0` LVS / PASS** | DRT DRC `0`, Antenna `0/0`, KLayout DRC **PASS (`182.87 s`)**, Netgen LVS **`36,513 == 36,513` devs / `36,307 == 36,307` nets**, Official TT Precheck **PASS** |
| **CellForge & Factored CRC32** | **`−36.75%` cells / `−30.33%` area** | Macro `chronos_crc32`: `351→222` cells (`3,392.78→2,363.86 µm²`, `−4,115.66 µm²` chip-wide), `SAT=PASS` · `6/6` micro kernels match ABC (`14c / 128.82 µm²`, `SAT=PASS`) |
| **Post-P&R Gate-Level Sim** | **`9/9` PASS (`0.946 s`)** | `132,144` cycles (`139.62 kcycles/s`), incl. **GL Test 6** (`0c` hot-swap), **GL Test 7** (trap Hi-Z), **GL Test 8** (5-lane zoo), and **GL Test 9** (Zero-Host Autonomous Meta-Lane Self-Synthesis `T=12c→20c, CS_N=1, Lane 2/3 jitter=0c`) |
| **Protocol Portfolio (Two-Tier)** | **`39` Flagships + `73` Archive (`112`)** | **Tier 1:** 39 full-fidelity flagships (incl. `mlt3_100basetx_tx`, `ami_t1_4state_tx`, `deglitch_rx`, `meta_self_synth`) · **Tier 2:** 73 compact post-freeze archive demos (scaled dividers disclosed) · **`30/30` semantic BFM suites (`0` edge-only)** · **`tcpdump` `.pcap` decode (ICMP+UDP)** |
| **Formal Proofs & Verification** | **100% GREEN** | Lean 4.38 (**`436` audited thms**, `pluplu-clang` `277.1 ms` + `aitp` `518.5 ms`, `0` forbidden axioms), **`48/48` SBY tasks (`18/18` suites**, incl. `isa_rtl_miter`, `chip_top_formal`, `meta_dma_iso`), **`6/6` interop**, **`689,152`-check Mealy/CRC Atlas**, **`2,500/2,500` fault stress**, **`103/103` mutants**, CDC **PASS** (`4,004` DFFs / `504` CTS nets), `SuperOpt` (`19→15` const words `−21.1%`), `drand` **`#6776025`** (`16/16` novel) |
| **Verification Loop Speed** | **`5.42 s` warm / `251.02 s` cold** | 15/15 gates GREEN (`2.22×` effective parallelism) |
| **FPGA Synthesis (ECP5)** | **`0` problems (`14.53 s`)** | `5 DP16KD`, `14,203 LUT4`, `2,966 TRELLIS_FF`, `401 CCU2C` *(synth only — no physical FPGA/RP2350 bench run yet)* |

---

## Frozen Chronos-6 Milestones

| Tag | Highlights | Artifacts |
|---|---|---|
| [`phase8-undisputed-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/phase8-undisputed-v1) | **Phase 8:** 108 FWs (0 edge-only, RMII 100M, USB-FS 12M, Auto I²C), 333 Lean Thms, 41 SBY Tasks, 3-Corner `ps`-Exact Skew & Live `/playground/` | [`docs/physical_limits.md`](docs/physical_limits.md) · [Live Playground](https://ksmzzang2003.github.io/tt-protocol-emulator/playground/) |
| `phase9-chronos51-v1` | **Phase 9 (Chronos-5.1):** `FIFO_DEPTH=16`, Full 2-FF CDC Sync, Reflected HW CRC (`0xA001`), `57.59/94.28/147.03 MHz`, 108 FWs, 359 Lean Thms, 41/41 SBY, 103/103 Mutants, Real WASM, ECP5 Synth | [`docs/results/fpga_synth_report.txt`](docs/results/fpga_synth_report.txt) |
| `phase10-architecture-formal-v1` | **Phase 10 (Chronos-5.2):** Cut SRAM→FIFO critical path (`59.76/96.94/150.98 MHz`, `0` vios @ `17.0 ns`), `45/45` SBY (symbolic ISA miter + full-chip `tt_um_chronos`), `tcpdump` `.pcap` decode (ICMP+UDP), two-tier `35` Flagships + `73` Archive | [`docs/results/external_wire_verify.json`](docs/results/external_wire_verify.json) |
| **`phase11-chronos6-lean-forge-v1`** | **Phase 11 (Chronos-6 Lean-Forge):** Factored single-XOR `chronos_crc32.sv` (**`−36.75%` cells / `−30.33%` area**), **4-state universal Mealy `LUT16`** (`MLT-3`, `AMI`, `Maj3 deglitch`), **Zero-Host Autonomous Meta-Lane DMA (`GL Test 9`, `0c` jitter)**, **`CellForge` + `NCOProof` + `Machine` + `SuperOpt` (`436` dual-kernel Lean thms)**, **`48/48` SBY**, **`689,152`-check Atlas**, **`39` Flagships + `73` Archive (`30/30` compliance)**, **`58.47/94.40/146.67 MHz` (`0` vios @ `17.2 ns`, `9×` tighter `uio_out` skew)** | [`docs/results/cellforge_benchmark.json`](docs/results/cellforge_benchmark.json) · [`docs/results/superopt_report.json`](docs/results/superopt_report.json) · [`docs/protocol_portfolio.md`](docs/protocol_portfolio.md) |

---

## Repository Map

```text
src/            Frozen Chronos-6 RTL (5 lanes, Mealy4 LUT16, factored CRC32, Meta-Lane DMA, 2-FF CDC, FIFO16)
crates/         Rust SSOT (isa_spec, chronos_asm, chronos_golden, chronos_fw, chronos_synth, chronos_dsl, chronos_wasm, chronos_cellforge, chronos_superopt)
firmware/       112 protocol firmware programs (*.asm: 39 Tier-1 Flagships + 73 Tier-2 Archive)
formal/         Lean 4.38 proofs (436 audited thms), 18 SymbiYosys suites (48 tasks, rIC3/bitwuzla) & wrappers, EQY specs
sim/ tb/        Verilator C++20<->Rust-FFI benches, 30/30 compliance, interop+pcap, 9/9 post-P&R GL sim
host/ fpga/     C99 + RP2350 MicroPython Host SDKs; turnkey ECP5/Artix-7 FPGA package
docs/           WRITEUP, protocol_portfolio, physical_limits, results/*.json, interactive WASM playground
scripts/        Automation: verify_fast, harden_local, bench_cellforge_vs_abc, mutation_test, cdc_check, run_atlas_proof
```

---

## Quick Verification

```bash
# 1. Verify frozen Chronos-6 silicon hashes + full fast formal/sim loop
./scripts/check_hardware_freeze.sh && ./scripts/verify_fast.sh

# 2. Run CellForge (micro + macro CRC32) & SuperOpt benchmarks
./scripts/bench_cellforge_vs_abc.sh
cargo run --release --bin chronos_superopt

# 3. Run post-P&R gate-level suite (9/9 incl. Zero-Host Meta-Lane Self-Synthesis)
./scripts/sim_gl.sh --force

# 4. Run full compliance, interop + tcpdump, blind synth, Atlas, fault stress & mutation audit
cargo run --release --bin chronos_compliance
cargo run --release --bin chronos_interop && ./scripts/verify_external_wire.sh
cargo run --release --bin chronos_synth_bench -- --seeds 64
./scripts/run_atlas_proof.sh
cargo run --release --bin chronos_fault_stress
./scripts/mutation_test.sh
```
