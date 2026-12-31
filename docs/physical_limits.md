# Chronos-5.2 Physical Limits, 3-Corner Pin Timing & Honest Proof Boundary

> Every timing, skew, and power figure below is extracted directly from the post-RCX flat 5-metal signoff reports in `runs/wokwi/59-openroad-stapostpnr/` by [`scripts/extract_3corner_skew.sh`](../scripts/extract_3corner_skew.sh) into [`docs/results/pin_timing_3corner.json`](results/pin_timing_3corner.json). Zero estimated or hand-edited numbers.

## 1. Three-Corner Post-RCX Signoff Summary (`tt_um_chronos`, Chronos-5.2 `5L_256x32_F16_2FF_REFL`)

| Metric | Slow (`nom_slow_1p08V_125C`) | Typical (`nom_typ_1p20V_25C`) | Fast (`nom_fast_1p32V_m40C`) |
|---|---:|---:|---:|
| **PVT** | 1.08 V, 125 °C (SS) | 1.20 V, 25 °C (TT) | 1.32 V, −40 °C (FF) |
| **Post-RCX `F_max`** | **59.7564 MHz** | **96.9408 MHz** | **150.9818 MHz** |
| **Total Power** | **15.750 mW** | **19.839 mW** | **24.681 mW** |
| Sequential / Clock / Comb / Macro | 9.982 / 5.164 / 0.277 / 0.327 mW | 12.464 / 6.614 / 0.340 / 0.421 mW | 15.105 / 8.464 / 0.433 / 0.680 mW |
| **Clock Cap (`clk`)** | 0.2083 pF | 0.2101 pF | 0.2125 pF |
| **Clock Tree Min / Max Rise** | 1,531.54 / 1,718.38 ps | 1,002.00 / 1,153.38 ps | 657.05 / 829.46 ps |
| **Setup / Hold Clock Skew** | 520.86 / −490.81 ps | 487.29 / −364.38 ps | 483.95 / −294.06 ps |
| **Worst Input Setup / Hold (`clk↑`)** | −689.42 / 1,446.37 ps | −473.81 / 959.10 ps | −331.42 / 680.01 ps |

*(Signoff delta vs. Chronos-5.1 `phase9-chronos51-v1`: `+2.17 / +2.66 / +3.95 MHz` across all 3 corners, setup clock skew `-45%`, wirelength `2.475 m` `-8.8%`, vias `291,356` `-8.2%`; **`0` setup and `0` hold violations at `17.0 ns` / `58.82 MHz` worst-case PVT**; `36,317` stdcells, `3,912` DFFs, `64.03%` core util, `36,326` LVS devices / `36,206` nets. Enabled by `ALLOW_SIMUL_FULL_PUSH(0)` severing the `u_sram/A_DOUT -> u_tx_fifo.mem` critical path + `sg13cmos5l_buf_4` + `RUN_POST_GRT_RESIZER_TIMING: false`.)*

## 2. Registered Output-FF Evidence & Pin-to-Pin Output Skew (`ps`-Exact)

Every external output pin (`uo_out[7:0]`, `uio_out[7:0]`, and `uio_oe[7:0]` — all **24 pins**) is driven directly by flip-flops clocked on `posedge clk` in `src/chronos_pin_matrix.sv`, with zero combinational logic between the final FF Q-pin and the macro boundary. That eliminates protocol-dependent output glitching and keeps pin-to-pin skew strictly bounded by clock-tree + local wire RC mismatch.

### Nominal Output Load (`0.039 pF`) — Pin-to-Pin Arrival Range & Skew

| Output Bus | Pins | Slow Rise Skew | Slow Fall Skew | Typ Rise Skew | Typ Fall Skew | Fast Rise Skew | Fast Fall Skew |
|---|---:|---:|---:|---:|---:|---:|---:|
| **`uo_out[7:0]`** | 8 | **1,421.84 ps** | **1,288.67 ps** | **1,006.09 ps** | **894.46 ps** | **753.00 ps** | **694.36 ps** |
| **`uio_out[7:0]`** | 8 | **1,363.07 ps** | **1,231.79 ps** | **948.67 ps** | **838.02 ps** | **691.11 ps** | **633.36 ps** |
| **`uio_oe[7:0]`** | 8 | **1,366.80 ps** | **1,232.20 ps** | **945.09 ps** | **833.60 ps** | **684.51 ps** | **626.26 ps** |
| **All 24 Outputs** | 24 | **1,422.24 ps** | **1,289.24 ps** | **1,006.37 ps** | **894.86 ps** | **753.22 ps** | **694.67 ps** |

### Heavy Output Load (`0.108 pF`) — Skew Load-Invariance Check

Under a 2.77× heavier load (`0.108 pF`), `all_24_outputs` pin-to-pin skew changes by ≤ 1.8 ps across all 3 corners:

| Corner | All-24 Rise Skew @ `0.039 pF` | All-24 Rise Skew @ `0.108 pF` | All-24 Fall Skew @ `0.039 pF` | All-24 Fall Skew @ `0.108 pF` |
|---|---:|---:|---:|---:|
| Slow (`1.08 V, 125 °C`) | 1,422.24 ps | 1,420.46 ps | 1,289.24 ps | 1,289.85 ps |
| Typ (`1.20 V, 25 °C`) | 1,006.37 ps | 1,006.21 ps | 894.86 ps | 896.07 ps |
| Fast (`1.32 V, −40 °C`) | 753.22 ps | 753.54 ps | 694.67 ps | 696.31 ps |

## 3. Architectural Upgrades & Silicon Physical Limits

1. **Clock Frequency Ceiling vs. Protocol Targets:**
   - **Slow corner (`1.08 V, 125 °C`):** **`59.7564 MHz`** (`+0.265 ns` setup / `+0.286 ns` hold @ `17.0 ns`). Protocols targeting **50 MHz** (`rmii_100m_rx_match`) and **48 MHz** (`usb_fs_12m_tx`, `usb_ls_*`) close cleanly with large margin across **all 3 corners** including SS 125 °C.
   - **Typical corner (`1.20 V, 25 °C`):** **`96.9408 MHz`** (`+36.94 MHz` headroom above the `60 MHz` nominal clock; `+152%` headroom at FF −40 °C `150.98 MHz`). Worst-case SS 125 °C is only `0.24 MHz` shy of `60 MHz` (downclock to `58 MHz` / `50 MHz` only if running at 1.08 V and 125 °C).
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
| **5-lane hot-swap isolation, global OD clamp, trap hi-Z, sticky RLC, 32-width MSB+refl GF(2) CRC, FIFO-16 ordering, Host SPI write-gate, symbolic ISA-to-RTL miter, full-chip `tt_um_chronos` top-level formal** | **PROVED (RTL)** | **45/45 SymbiYosys (SBY) formal tasks** (`17/17` suites, `bitwuzla` BMC/cover + `rIC3` k-induction) on frozen `src/*.sv` + `formal/sby/wrappers/` | Bounded depth / k-induction proves module-level and full-chip port-level RTL invariants; SRAM cell internals are modeled abstractly. |
| **External wire-format decode (`tcpdump` + pure Python)** | **VERIFIED (Independent)** | Apple `/usr/sbin/tcpdump -nn -vvv -e -r docs/results/chronos_10baset_capture.pcap` cleanly decodes raw Manchester-demodulated `IEEE 802.3 + IPv4 + ICMP` (42B, `0xb1a8127e`) and `UDP` (54B, `0x974c4986`), zero bad cksum + pure-Python `zlib.crc32` / Modbus `0x0bc4` / USB CRC-16 / DShot600 | Digital Verilated pin capture demodulated into standard `.pcap`; no physical magnetics/PHY yet. |
| **Two-tier protocol portfolio (`35` Flagships + `73` Archive)** | **VERIFIED (Sim)** | **`35` Tier-1 Full-Fidelity Real-Rate Flagship firmwares** (26 protocols/architectures) + `73` Tier-2 Post-Freeze Flexibility Archive demos (some time-scaled for compact cycle budgets, honestly disclosed in [`protocol_portfolio.md`](protocol_portfolio.md)) — **`29/29` BFM suites (`0` `check_tx_fw` shortcuts)** + **`6/6` multi-layer interop** + **`2,500/2,500` fault stress** + **`103/103` mutation tests** + **`427,008`-check Atlas** | Simulation covers exercised scenarios and randomized seeds, not every reachable state of a 5-lane chip simultaneously. |
| **Gate-level & Post-PnR physical correctness** | **SIGNED OFF** | Flat 5-metal GDS (`0` DRT/KLayout DRC, `0` Ant, `0` Netgen LVS `36,326` devs / `36,206` nets), TT Precheck **PASS**, **`8/8` module EQY**, **`8/8` local GL test** (`109,728` cycles in `0.851 s` = `128.87 kcycles/s`) | Full-chip flat Yosys `equiv_induct` timed out (150 s) on the 36,317-cell renamed post-P&R netlist; RTL↔gate coverage therefore uses 8/8 module EQY + 8/8 post-P&R GL sim + Netgen LVS. Does not cover silicon process defects or analog ESD parasitics. |
| **3-corner timing, power & pin-to-pin skew** | **MEASURED** | OpenROAD post-RCX `.lib`/`.rpt` (`59.76 / 96.94 / 150.98 MHz`, `15.75 / 19.84 / 24.68 mW`, `487.3 ps` typ clk skew, `948.7r / 838.0f ps` typ `uio_out` skew, `1,006.4r / 894.9f ps` typ all-24 skew @ 39 fF) | Static timing assumes ideal TT carrier supply & specified `.sdc` constraints; real PCB/wirebond loading shifts absolute delays. |
| **Clock domain crossing & reset structure** | **VERIFIED (Structural)** | `scripts/cdc_check.py`: `3,912` DFFs, `5` SRAMs, `0` latches, `3,917/3,917` `.CLK/.A_CLK` on `492` CTS nets, **full 2-FF sync on all 16 protocol inputs** + 2/3-FF Host SPI sync | Structural check verifies topology & synchronizer depth; analog metastability MTBF still depends on external transition rates and supply voltage. |
| **Turnkey FPGA synthesis (ECP5 / Artix-7)** | **SYNTH ONLY** | `scripts/synth_fpga_check.sh` (Yosys `synth_ecp5 -abc9`): **`5 DP16KD`, `13,827 LUT4`, `2,874 TRELLIS_FF`, `397 CCU2C`, `0` problems** | **No physical FPGA / RP2350 / logic-analyzer bench capture yet.** Explicitly disclosed as synthesis + RTL/GL simulation only. |
| **Two-way live Ethernet ping / USB host enumeration on real wire** | **NOT DONE** | Digital loopback/BFM/interop verified (`IEEE 802.3+IPv4+ICMP`, `USB-LS HID`, `USB-FS`, `RMII 100M`, `i2c_auto_target`, `Modbus RTU 0xA001`) | Digital BFM verification only; no physical magnetics, PHY, or live OS USB host tested yet. |
