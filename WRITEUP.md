# Chronos-5 (`tt_um_chronos`) — Technical Writeup

**Tiny Tapeout × Jane Street Protocol Emulator ASIC Competition**  
**Process:** IHP 130 nm CMOS5L (`ihp-sg13cmos5l`, 5-metal stack; routing `Metal2–Metal4`)  
**Allocation:** `8×4` Tiny Tapeout tiles (`1,724.16 × 710.64 µm`, `1.225 mm²`)  
**Tags:** [`phase5-gds-signoff-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/phase5-gds-signoff-v1) (frozen signed-off silicon) · [`phase5-accel-freeze-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/phase5-accel-freeze-v1) (hardware freeze & acceleration) · `phase6-moonshots-v1` · `phase7-grandslam-v1` · `phase8-undisputed-v1`

> **Judges: Start Here (60-Second Verification)**
> - **Interactive Browser Playground (zero install, 108 FWs + real JS interpreter + 3-corner skew):** https://ksmzzang2003.github.io/tt-protocol-emulator/playground/
> - **Live 3D GDS Viewer (actual signed-off silicon):** https://ksmzzang2003.github.io/tt-protocol-emulator/
> - **One-command local audit (`~1 s` warm):** `./scripts/check_hardware_freeze.sh && ./scripts/verify_fast.sh`
> - **Honest Limits & Proof Boundary (`ps`-exact 3-corner skew):** [`docs/physical_limits.md`](docs/physical_limits.md)
> - **Competitor Matrix (26+ entries):** [`docs/competitive_benchmark.md`](docs/competitive_benchmark.md)

![Chronos-5 8x4 GDSII Layout](docs/chronos5_gds_layout.png)

---

## 1. Executive Summary

**Chronos-5** is a **hardware-frozen, GDS-signed-off, formally verified 5-lane protocol emulator ASIC** engineered to win on **every official Jane Street scoring criterion** simultaneously: post-freeze flexibility, protocol breadth with independent bit-accurate decoders, unique hardware capabilities, rigorous end-to-end formal verification, and live zero-install judge usability.

Rather than adding brittle protocol-specific silicon, Chronos-5 pairs **5 identical Zero-Bubble Direct-SRAM lanes** (`1,280 × 32-bit` foundry SRAM instructions = `40 Kbit`) with orthogonal hardware primitives: an 8-deep TX/RX FIFO pair per lane, a 16-bit inter-lane mailbox crossbar, a 1..32-bit programmable GF(2) CRC engine, a 16-bit Line-Code LUT + sticky Run-Length Counter (for NRZI/differential/bit-stuffing), a 16-bit fractional NCO, hardware open-drain non-contention clamping, fail-safe trap pin disengage (guaranteed Hi-Z), and autonomous 24-pin `CSR_PIN_RECLAIM`.

**All 85 post-freeze firmwares, formal expansions, and demos run on the exact unchanged `phase5-gds-signoff-v1` silicon** (`17/17` SHA-256 hashes verified by [`scripts/check_hardware_freeze.sh`](scripts/check_hardware_freeze.sh)):

| Dimension | Live Measured Result | Proof / Artifact |
| :--- | :--- | :--- |
| **Silicon Signoff** | **0 DRT DRC · 0 KLayout DRC · 0 Antenna · 0 Netgen LVS** (`31,516` devs / `31,300` nets) · Official TT Precheck **PASS** | [`docs/results/`](docs/results/) |
| **3-Corner Post-RCX `F_max` & Skew** | **`54.57` / `88.30` / `135.99 MHz`** · Power `10.95` / `13.80` / `17.21 mW` · All-24 output pin skew @ 39 fF: **`284.2 r / 282.2 f ps`** (typ) | [`docs/physical_limits.md`](docs/physical_limits.md) · [`pin_timing_3corner.json`](docs/results/pin_timing_3corner.json) |
| **Protocol Universe (0 Edge-Only!)** | **108 firmwares** (`85` added post-freeze, **0 RTL edits**), **29/29 BFM suites PASS** (`0.117 s`, **`check_tx_fw` count = `0`**) incl. **100 Mb/s RMII**, **12 Mb/s USB-FS**, **Auto I²C Target** | [`docs/protocol_portfolio.md`](docs/protocol_portfolio.md) |
| **Post-P&R Gate-Level Sim** | **8/8 PASS** (`109,728` cycles in **`0.739 s`** = `148.41 kcycles/s`), incl. **0-cycle Hot-Swap** & **5-Lane Real-Protocol Zoo** | [`tb/tb_gl.cpp`](tb/tb_gl.cpp) |
| **Official TT Cloud CI** | **4/4 ALL GREEN: `gds` ✅ · `gl_test` ✅ · `precheck` ✅ · `viewer` ✅** + `test` ✅ · `docs` ✅ · `Hardware Freeze Check` ✅ + `site.yaml` (`/playground/`) | `.github/workflows/` |
| **Blind Unknown-Protocol Synth** | **`64/64` seeds PASS** across 4 families · `64/64` valid reply · `64/64` glitch trap `0xE2` · `294,861` bg edges @ **0c jitter** | [`moonshot_synth_report.json`](docs/results/moonshot_synth_report.json) |
| **Exhaustive Line-Code & CRC Atlas** | **`262,144` LUT16 + `131,072` RLC states** (`0` err) + **13 std & `1,024` GF(2) CRC polys × `32` widths** (`0` err) | [`atlas_proof_report.json`](docs/results/atlas_proof_report.json) |
| **2,500-Case Fault Stress Suite** | **`2,500 / 2,500` PASS (`100.0%`)** across 7 fault categories (`274,075` hot-swap bg edges @ **0c jitter**) | [`docs/fault_stress_report.md`](docs/fault_stress_report.md) |
| **Timing-Typed DSL (`chronos_dsl`)** | **6/6 `.cdsl` examples** compile, emit Lean 4 certs & pass static/golden checks; `±1c` & out-of-bounds rejected at compile time | [`crates/chronos_dsl/`](crates/chronos_dsl/) |
| **Dual-Kernel Lean 4 Proofs** | **`333` audited theorems**, **0 forbidden axioms** — `pluplu-clang` **`272.0 ms`**, `aitp` **`562.8 ms`** (`69,265` decls) | [`formal/lean/Chronos/`](formal/lean/Chronos/) |
| **Hardware Formal + EQY** | **`41/41` SymbiYosys tasks** (`bitwuzla` BMC/cover + `rIC3` unbounded induction across 15 suites, incl. 7 wrapper harnesses outside `src/`) + **6/6 + 2 EQY** | [`formal/sby/`](formal/sby/) |
| **Mutation Testing** | **`63/63` killed (`100.0%`)** (Class A SBY `15/15`, Class B Verilator `30/30`, Class C Timing `18/18`, Lean mutant `KILLED`) | [`docs/mutation_testing.md`](docs/mutation_testing.md) |
| **Structural CDC & Reset Audit** | **PASS**: 1 clock (`clk`), 1 async reset (`rst_n`), `3,221` DFFs, `0` latches, `3,226/3,226` `.CLK/.A_CLK` on CTS nets | [`cdc_report.txt`](docs/results/cdc_report.txt) |
| **Live `drand` Blind Challenge** | **Round `#6773764`** (`2026-12-30T15:19:00Z`, strictly post-freeze) — **5/5 drawn protocols + 12/12 blind synth seeds PASS** | [`docs/blind_challenge.md`](docs/blind_challenge.md) |
| **Host SDKs (Silicon-Verified)** | C99 `chronos_host.h` (`READ_CSR` 3B fix, `READ_SRAM`, burst `POP_RX_FIFO`, `hot_swap_lane` **0c jitter on real 5-lane silicon**) + RP2350 MicroPython | [`host/`](host/) |

---

## 2. Architecture Overview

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

- **Zero-Bubble Direct-SRAM Fetch:** Every non-blocking instruction — including `JMP`, `CALL`, `RET`, `BR_COND` (taken or fall-through), and `LOOP_SET` wrap — executes in exactly `1 + delay` cycles, making static timing analysis and Lean 4 zero-drift proofs exact.
- **Per-Lane Orthogonal Primitives:** Single 17-bit add/sub unit, single 16-bit barrel shifter via zero-gate `bitrev16`, single register writeback port, 16-bit OSR/ISR, 1..32-bit GF(2) CRC/LFSR (`chronos_crc32`), 16-bit `LUT16` + sticky 3-bit `RLC` (`chronos_line_unit`), 16-bit fractional NCO, and 8-deep TX/RX FWFT FIFOs (`chronos_fifo`).
- **24-Pin Autonomous Reclaim (`CSR_PIN_RECLAIM=1`):** Safely isolates Host SPI (`spi_cs_n = 1`, `spi_sck = 0`, `spi_mosi = 0`) and releases `ui_in[0..2]` + `uo_out[0..1]` for full standalone 24-pin protocol operation (proven in `GL Test 5`, `Suite 14`, and `pin_reclaim_iso.sby`).

### The `Metal3` Routing Wall & Open-Center Atrium Breakthrough
IHP's 5-metal `ihp-sg13cmos5l` stack leaves only three routing layers (`Metal2–Metal4`), making horizontal `Metal3` tracks scarce when placing five `256×32` SRAM macros. Our initial flat layouts choked on `Metal3` overflow and stalled DRT for 17+ hours on bumper-to-bumper `Metal2` pin access. By switching to the **`5L_256x32_F8` open-center atrium floorplan** (four corner SRAMs + lower-center SRAM 4 creating a `572 × 582 µm` routing atrium), removing double-width clock NDRs, applying split setup/hold uncertainty (`0.25 / 0.05 ns`), and adding `GPL_CELL_PADDING: 4` / `DPL_CELL_PADDING: 4` + custom `GRT_LAYER_ADJUSTMENTS`, global routing collapsed to **`0 / 0 / 0` overflow in 3–5 s** and DRT finished cleanly in **~11–13 min with 0 DRC, 0 Antenna, and 0 Netgen LVS errors**.

---

## 3. What Is Proved vs. What Is Not Proved

See [`docs/physical_limits.md`](docs/physical_limits.md) for the complete 3-corner `ps`-exact table and hardware boundary disclosure.

| Property | Status | Evidence | Honest Caveat |
|---|---|---|---|
| **ISA, 16 opcodes, 5-lane hot-swap trace isolation, CRC/LUT16/RLC/NCO/XBar/FIFO models, 108-FW timing algebra** | **PROVED** | **`333` Lean 4.38 theorems** (`pluplu-clang` + `aitp`, 0 forbidden axioms) | Formal Lean model; RTL equivalence checked separately below. |
| **Frozen RTL safety (Host SPI write gate, pin reclaim isolation, global OD clamp, trap Hi-Z, sticky RLC, 32b CRC, FIFO ordering)** | **PROVED (RTL)** | **`41/41` SBY tasks** (`bitwuzla` BMC/cover + `rIC3` induction) on frozen `src/*.sv` + `formal/sby/wrappers/` | Bounded depth / k-induction; SRAM cell internals abstracted. |
| **108-FW behavioral protocol parity (0 edge-only checks!)** | **VERIFIED (Sim)** | **`29/29` BFM suites** (`0.117 s`, `check_tx_fw` count = `0`) + **`8/8` GL tests** + **`2,500` fault stress** + **`63/63` mutants** | Simulation covers exercised scenarios & random seeds, not exhaustive 5-lane state space. |
| **3-corner timing, power & pin-to-pin output skew** | **MEASURED** | Post-RCX `.lib`/`.rpt`: `54.57 / 88.30 / 135.99 MHz`, `284.2 r / 282.2 f ps` typ all-24 skew @ `0.039 pF` | 60 MHz baseline suite relies on TT 25 °C (`88.30 MHz`); 48/50 MHz protocols (USB, RMII) close SS 125 °C. |
| **Single-FF protocol pin sync vs 2/3-FF Host SPI sync** | **NOT PROVED** | `cdc_check.py`: 1 clock, `3,221` DFFs, `0` latches | Protocol pins trade metastability MTBF for 1-cycle turnaround latency. |
| **Physical FPGA bench / live Ethernet or USB wire capture** | **NOT DONE** | *Disclosed explicitly* | 100% digital verification today (formal + Verilator + GL + Cloud CI); FPGA bench planned next. |

---

## 4. Reproducing Everything

```bash
./scripts/check_hardware_freeze.sh                      # 17/17 frozen silicon SHA-256
./scripts/verify_fast.sh                                # 15/15 gates (~1s warm, ~39s cold)
cargo run --release -p chronos_sim --bin chronos_compliance   # 29/29 suites, 108 FWs, 0 edge-only
./scripts/check_lean.sh --force Chronos                 # 333 thms via pluplu-clang + aitp
./scripts/run_sby_parallel.sh --force                   # 41/41 SBY tasks (15 suites)
./scripts/extract_3corner_skew.sh                       # 3-corner ps-exact pin timing & skew
./scripts/mutation_test.sh                              # 63/63 parallel mutants (SBY+VL+Lean)
python3 scripts/cdc_check.py                            # Structural RTL + GL CDC/reset audit
python3 scripts/drand_blind_challenge.py                # Live post-freeze drand blind challenge
```

See [`docs/competitive_benchmark.md`](docs/competitive_benchmark.md) for the competitive analysis and [`AI_USAGE.md`](AI_USAGE.md) for our transparent AI-assisted engineering disclosure.
