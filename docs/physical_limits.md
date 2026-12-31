# Chronos-5.1 Physical Limits, 3-Corner Pin Timing & Honest Proof Boundary

> Every timing, skew, and power figure below is extracted directly from the post-RCX flat 5-metal signoff reports in `runs/wokwi/59-openroad-stapostpnr/` by [`scripts/extract_3corner_skew.sh`](../scripts/extract_3corner_skew.sh) into [`docs/results/pin_timing_3corner.json`](results/pin_timing_3corner.json). Zero estimated or hand-edited numbers.

## 1. Three-Corner Post-RCX Signoff Summary (`tt_um_chronos`, Chronos-5.1 `5L_256x32_F16_2FF_REFL`)

| Metric | Slow (`nom_slow_1p08V_125C`) | Typical (`nom_typ_1p20V_25C`) | Fast (`nom_fast_1p32V_m40C`) |
|---|---:|---:|---:|
| **PVT** | 1.08 V, 125 °C (SS) | 1.20 V, 25 °C (TT) | 1.32 V, −40 °C (FF) |
| **Post-RCX `F_max`** | **57.5908 MHz** | **94.2805 MHz** | **147.0333 MHz** |
| **Total Power** | **15.055 mW** | **18.967 mW** | **23.615 mW** |
| Sequential / Clock / Comb / Macro | 9.414 / 5.065 / 0.267 / 0.309 mW | 11.760 / 6.483 / 0.325 / 0.398 mW | 14.260 / 8.300 / 0.413 / 0.642 mW |
| **Clock Cap (`clk`)** | 0.2831 pF | 0.2850 pF | 0.2873 pF |
| **Clock Tree Min / Max Rise** | 1,635.20 / 2,145.82 ps | 1,014.20 / 1,528.64 ps | 662.79 / 1,171.52 ps |
| **Setup / Hold Clock Skew** | 946.65 / −744.33 ps | 888.66 / −686.00 ps | 839.40 / −639.40 ps |
| **Worst Input Setup / Hold (`clk↑`)** | −641.50 / 1,820.13 ps | −566.76 / 1,292.16 ps | −484.91 / 985.60 ps |

*(Signoff delta vs. Chronos-5 `5L_256x32_F8`: `+3.02 / +5.98 / +11.04 MHz` across all 3 corners; `0` setup and `0` hold violations at `18.0 ns` / `55.56 MHz` worst-case PVT; `36,939` stdcells, `3,912` DFFs, `64.60%` core util, `36,948` LVS devices / `36,774` nets.)*

## 2. Registered Output-FF Evidence & Pin-to-Pin Output Skew (`ps`-Exact)

Every external output pin (`uo_out[7:0]`, `uio_out[7:0]`, and `uio_oe[7:0]` — all **24 pins**) is driven directly by flip-flops clocked on `posedge clk` in `src/chronos_pin_matrix.sv`, with zero combinational logic between the final FF Q-pin and the macro boundary. That eliminates protocol-dependent output glitching and keeps pin-to-pin skew strictly bounded by clock-tree + local wire RC mismatch.

### Nominal Output Load (`0.039 pF`) — Pin-to-Pin Arrival Range & Skew

| Output Bus | Pins | Slow Rise Skew | Slow Fall Skew | Typ Rise Skew | Typ Fall Skew | Fast Rise Skew | Fast Fall Skew |
|---|---:|---:|---:|---:|---:|---:|---:|
| **`uo_out[7:0]`** | 8 | **763.82 ps** | **730.99 ps** | **619.42 ps** | **594.60 ps** | **530.07 ps** | **517.55 ps** |
| **`uio_out[7:0]`** | 8 | **282.83 ps** | **249.87 ps** | **245.64 ps** | **233.15 ps** | **245.77 ps** | **247.92 ps** |
| **`uio_oe[7:0]`** | 8 | **991.15 ps** | **933.08 ps** | **769.77 ps** | **720.16 ps** | **634.84 ps** | **613.69 ps** |
| **All 24 Outputs** | 24 | **1,003.46 ps** | **945.22 ps** | **778.06 ps** | **728.21 ps** | **640.66 ps** | **619.37 ps** |

### Heavy Output Load (`0.108 pF`) — Skew Load-Invariance Check

Under a 2.77× heavier load (`0.108 pF`), `all_24_outputs` pin-to-pin skew changes by ≤ 2.3 ps across all 3 corners:

| Corner | All-24 Rise Skew @ `0.039 pF` | All-24 Rise Skew @ `0.108 pF` | All-24 Fall Skew @ `0.039 pF` | All-24 Fall Skew @ `0.108 pF` |
|---|---:|---:|---:|---:|
| Slow (`1.08 V, 125 °C`) | 1,003.46 ps | 1,004.28 ps | 945.22 ps | 947.51 ps |
| Typ (`1.20 V, 25 °C`) | 778.06 ps | 778.53 ps | 728.21 ps | 730.52 ps |
| Fast (`1.32 V, −40 °C`) | 640.66 ps | 642.11 ps | 619.37 ps | 621.51 ps |

## 3. Architectural Upgrades & Silicon Physical Limits

1. **Clock Frequency Ceiling vs. Protocol Targets:**
   - **Slow corner (`1.08 V, 125 °C`):** **`57.5908 MHz`** (`+0.636 ns` setup / `+0.251 ns` hold @ `18.0 ns`). Protocols targeting **50 MHz** (`rmii_100m_rx_match`) and **48 MHz** (`usb_fs_12m_tx`, `usb_ls_*`) close cleanly across **all 3 corners** including SS 125 °C.
   - **Typical corner (`1.20 V, 25 °C`):** **`94.2805 MHz`** (`+34.28 MHz` headroom above the `60 MHz` nominal clock; `+145%` headroom at FF −40 °C `147.03 MHz`). Worst-case SS 125 °C still falls `2.41 MHz` short of `60 MHz` (downclock to `55 MHz` / `50 MHz` only if running at 1.08 V and 125 °C).
   - **Tiny Tapeout Package/Board I/O Limit:** External Tiny Tapeout PCB/RP2040/carrier-board pad capacitance and bondwire inductance will limit actual off-chip single-ended toggle rates below internal core `F_max`.
2. **Full 2-FF CDC Synchronization on ALL Inputs (Upgraded in Chronos-5.1):**
   - **Host SPI (`src/chronos_host_spi.sv`):** Uses **2/3-FF synchronizers** on asynchronous `spi_cs_n`, `spi_sck`, and `spi_mosi`.
   - **Protocol Pins (`src/chronos_pin_matrix.sv`):** Upgraded from 1-FF (Chronos-5) to **full 2-FF CDC-safe synchronizers** (`ui_sync1_q -> ui_sync_q`, `uio_sync1_q -> uio_sync_q`) on **all 16 external protocol pads** (`ui_in[7:0]`, `uio_in[7:0]`).
3. **FIFO Depth & Instruction Memory Capacity:**
   - **Doubled FIFOs (`FIFO_DEPTH=16`, `FIFO_PTR_W=4`):** Enables lossless single-burst 14-delta wire capture with zero Lane 0 reset.
   - **256 × 32-bit words per lane** (`5 × 1 KiB = 5 KiB` total across 5 lanes using 5× `RM_IHPSG13_1P_256x32_c2_bm_bist` macros). Protocols requiring >256 instructions stream payload data via the Host TX/RX FIFOs or chain multiple lanes across the crossbar.
4. **Native Hardware Reflected CRC (`reflect=1`):**
   - `src/chronos_crc32.sv` supports **both** MSB-first (`reflect=0`) and LSB-first reflected (`reflect=1`) GF(2) polynomials across widths `1..32` — including standard Modbus RTU `0xA001`, Maxim 1-Wire `0x8C`, and IEEE 802.3 `0xEDB88320`.
5. **No Sub-Cycle Output Edges:**
   - Edges are strictly aligned to the synchronous `clk` period (no DDR/phase-interpolated sub-cycle delay lines). At `60 MHz` that is `16.7 ns` edge granularity (`10.6 ns` at typ `F_max`).

## 4. What Is Proved vs. What Is Not Proved

| Claim / Property | Status | Exact Evidence / Tool | Honest Boundary / Caveat |
|---|---|---|---|
| **ISA encoding, field bounds, 16 opcode round-trips, MSB+refl CRC algebra, LUT16/RLC, branching ∀b timing, 5-lane hot-swap non-interference** | **PROVED** | **359 Lean 4 theorems** dual-checked by `pluplu-clang` + `aitp` (`0` `sorryAx`, `0` `ofReduceBool`, `0` `trustCompiler`, `0` `native_decide`) | Proves the formal Lean model & generated firmware timing certificates; RTL equivalence is checked separately via SBY + Verilator lockstep + GL. |
| **5-lane hot-swap isolation, global OD clamp, trap hi-Z, sticky RLC, 32-width MSB+refl GF(2) CRC, FIFO-16 ordering, Host SPI write-gate** | **PROVED (RTL)** | **41/41 SymbiYosys (SBY) formal tasks** (`15/15` suites, `bitwuzla` BMC/cover + `rIC3` k-induction) on frozen `src/*.sv` + `formal/sby/wrappers/` | Bounded depth / k-induction proves module-level RTL invariants; SRAM cell internals are modeled abstractly. |
| **Full-chip functional parity (108 FWs, 0 edge-only checks) + multi-layer interop** | **VERIFIED (Sim)** | Verilated `tt_um_chronos` + Rust golden lockstep (`29/29` BFM suites, `108` FWs, **`0` `check_tx_fw` shortcuts**) + **`6/6` multi-layer interop** + **`2,500/2,500` fault stress** + **`103/103` mutation tests** + **`427,008`-check Atlas** | Simulation covers exercised scenarios and randomized seeds, not every reachable state of a 5-lane chip simultaneously. |
| **Gate-level & Post-PnR physical correctness** | **SIGNED OFF** | Flat 5-metal GDS (`0` DRT/KLayout DRC, `0` Ant, `0` Netgen LVS `36,948` devs / `36,774` nets), TT Precheck **PASS**, **`8/8` local GL test** (`109,728` cycles in `1.002 s`) | Standard open-source PDK/OpenROAD/Netgen/KLayout signoff; does not cover silicon process defects or analog ESD/pad-ring parasitics beyond the macro `.lib`/`.sdf`. |
| **3-corner timing, power & pin-to-pin skew** | **MEASURED** | OpenROAD post-RCX `.lib`/`.rpt` (`57.59 / 94.28 / 147.03 MHz`, `15.06 / 18.97 / 23.62 mW`, `245.6r / 233.2f ps` typ `uio_out` skew, `778.1r / 728.2f ps` typ all-24 skew @ 39 fF) | Static timing assumes ideal TT carrier supply & specified `.sdc` constraints; real PCB/wirebond loading shifts absolute delays. |
| **Clock domain crossing & reset structure** | **VERIFIED (Structural)** | `scripts/cdc_check.py`: `3,912` DFFs, `5` SRAMs, `0` latches, `3,917/3,917` `.CLK/.A_CLK` on `493` CTS nets, **full 2-FF sync on all 16 protocol inputs** + 2/3-FF Host SPI sync | Structural check verifies topology & synchronizer depth; analog metastability MTBF still depends on external transition rates and supply voltage. |
| **Turnkey FPGA synthesis (ECP5 / Artix-7)** | **SYNTH ONLY** | `scripts/synth_fpga_check.sh` (Yosys `synth_ecp5 -abc9`): **`5 DP16KD`, `14,403 LUT4`, `2,874 TRELLIS_FF`, `397 CCU2C`, `0` problems** | **No physical FPGA / RP2350 / logic-analyzer bench capture yet.** Explicitly disclosed as synthesis + RTL/GL simulation only. |
| **Two-way live Ethernet ping / USB host enumeration on real wire** | **NOT DONE** | Digital loopback/BFM/interop verified (`IEEE 802.3+IPv4+ICMP`, `USB-LS HID`, `USB-FS`, `RMII 100M`, `i2c_auto_target`, `Modbus RTU 0xA001`) | Digital BFM verification only; no physical magnetics, PHY, or live OS USB host tested yet. |
