# Chronos-6 Physical Limits, 3-Corner Pin Timing & Honest Proof Boundary

> Every timing, skew, and power figure below is extracted directly from the post-RCX flat 5-metal signoff reports in `runs/wokwi/58-openroad-stapostpnr/` by [`scripts/extract_3corner_skew.sh`](../scripts/extract_3corner_skew.sh) into [`docs/results/pin_timing_3corner.json`](results/pin_timing_3corner.json). Zero estimated or hand-edited numbers.

## 1. Three-Corner Post-RCX Signoff Summary (`tt_um_chronos`, Chronos-6 `5L_256x32_F16_2FF_REFL_M4_META`)

| Metric | Slow (`nom_slow_1p08V_125C`) | Typical (`nom_typ_1p20V_25C`) | Fast (`nom_fast_1p32V_m40C`) |
|---|---:|---:|---:|
| **PVT** | 1.08 V, 125 °C (SS) | 1.20 V, 25 °C (TT) | 1.32 V, −40 °C (FF) |
| **Post-RCX `F_max`** | **58.4737 MHz** | **94.3969 MHz** | **146.6651 MHz** |
| **Setup / Hold Slack (@ `17.2 ns`)** | **+0.0983 / +0.3221 ns** | **+6.6064 / +0.1729 ns** | **+10.3817 / +0.0812 ns** |
| **Total Power** | **15.887 mW** | **20.007 mW** | **24.884 mW** |
| Sequential / Clock / Comb / Macro | 10.097 / 5.166 / 0.297 / 0.326 mW | 12.607 / 6.616 / 0.365 / 0.419 mW | 15.276 / 8.467 / 0.465 / 0.676 mW |
| **Setup / Hold Clock Skew** | 630.92 / −497.15 ps | 456.61 / −372.35 ps | 417.81 / −299.05 ps |
| **Worst Input Setup / Hold (`clk↑`)** | 892.51 / 1,490.86 ps | 508.01 / 991.12 ps | 254.66 / 706.90 ps |

*(Signoff delta vs. Chronos-5.2: added **4-state universal Mealy `LUT16`**, **autonomous on-chip Meta-Lane DMA**, and **`−36.75%`-cell / `−30.33%`-area factored single-XOR `chronos_crc32.sv`** (`−516` cells / `−4,115.66 µm²` chip-wide across 4 lanes) → net only `+187` stdcells (`36,504` total), **`64.71%` core util**, **`2.430 m` WL (`−45 mm` vs 5.2)**, `293,306` vias, **`0` setup / `0` hold violations at `17.2 ns` (`58.14 MHz`) worst-case PVT**, `0` DRT DRC, `0` Antenna (`85` DRT diodes), KLayout DRC **PASS (`182.87 s`)**, Netgen LVS **`36,513 == 36,513` devices / `36,307 == 36,307` nets**, Official TT Precheck **PASS**.)*

## 2. Registered Output-FF Evidence & Pin-to-Pin Output Skew (`ps`-Exact)

Every external output pin (`uo_out[7:0]`, `uio_out[7:0]`, and `uio_oe[7:0]` — all **24 pins**) is driven directly by flip-flops clocked on `posedge clk` in `src/chronos_pin_matrix.sv`, with zero combinational logic between the final FF Q-pin and the macro boundary. That eliminates protocol-dependent output glitching and cuts `uio_out` pin-to-pin skew to **~103 ps** typ (**~9× tighter** than Chronos-5.2's `948.7 ps`!).

### Nominal Output Load (`0.039 pF`) — Pin-to-Pin Arrival Range & Skew

| Output Bus | Pins | Slow Rise Skew | Slow Fall Skew | Typ Rise Skew | Typ Fall Skew | Fast Rise Skew | Fast Fall Skew |
|---|---:|---:|---:|---:|---:|---:|---:|
| **`uo_out[7:0]`** | 8 | **489.84 ps** | **468.99 ps** | **384.65 ps** | **367.48 ps** | **319.43 ps** | **310.66 ps** |
| **`uio_out[7:0]`** | 8 | **90.70 ps** | **76.22 ps** | **103.09 ps** | **90.03 ps** | **105.29 ps** | **99.87 ps** |
| **`uio_oe[7:0]`** | 8 | **618.10 ps** | **580.94 ps** | **481.80 ps** | **453.46 ps** | **399.89 ps** | **384.62 ps** |
| **All 24 Outputs** | 24 | **644.17 ps** | **607.80 ps** | **496.75 ps** | **469.13 ps** | **408.05 ps** | **393.22 ps** |

### Heavy Output Load (`0.108 pF`) — Skew Load-Invariance Check

Under a 2.77× heavier load (`0.108 pF`), `all_24_outputs` pin-to-pin skew changes by ≤ 2.5 ps across all 3 corners:

| Corner | All-24 Rise Skew @ `0.039 pF` | All-24 Rise Skew @ `0.108 pF` | All-24 Fall Skew @ `0.039 pF` | All-24 Fall Skew @ `0.108 pF` |
|---|---:|---:|---:|---:|
| Slow (`1.08 V, 125 °C`) | 644.17 ps | 645.63 ps | 607.80 ps | 610.31 ps |
| Typ (`1.20 V, 25 °C`) | 496.75 ps | 497.87 ps | 469.13 ps | 471.47 ps |
| Fast (`1.32 V, −40 °C`) | 408.05 ps | 409.61 ps | 393.22 ps | 395.33 ps |

## 3. Architectural Upgrades & Silicon Physical Limits

1. **Clock Frequency Ceiling vs. Protocol Targets:**
   - **Slow corner (`1.08 V, 125 °C`):** **`58.4737 MHz`** (`+0.0983 ns` setup / `+0.3221 ns` hold @ `17.2 ns`). Protocols targeting **50 MHz** (`rmii_100m_rx_match`) and **48 MHz** (`usb_fs_12m_tx`, `usb_ls_*`) close cleanly with large margin across **all 3 corners** including SS 125 °C.
   - **Typical corner (`1.20 V, 25 °C`):** **`94.3969 MHz`** (`+34.40 MHz` headroom above the `60 MHz` nominal clock; `+144%` headroom at FF −40 °C `146.67 MHz`). Worst-case SS 125 °C is `1.53 MHz` shy of `60 MHz` (use fractional NCO or downclock to `58 MHz` / `50 MHz` only at 1.08 V and 125 °C).
   - **Tiny Tapeout Package/Board I/O Limit:** External Tiny Tapeout PCB/RP2040/carrier-board pad capacitance and bondwire inductance will limit actual off-chip single-ended toggle rates below internal core `F_max`.
2. **Full 2-FF CDC Synchronization on ALL Inputs:**
   - **Host SPI (`src/chronos_host_spi.sv`):** Uses **2/3-FF synchronizers** on asynchronous `spi_cs_n`, `spi_sck`, and `spi_mosi`.
   - **Protocol Pins (`src/chronos_pin_matrix.sv`):** Full **2-FF CDC-safe synchronizers** (`ui_sync1_q -> ui_sync_q`, `uio_sync1_q -> uio_sync_q`) on **all 16 external protocol pads** (`ui_in[7:0]`, `uio_in[7:0]`).
3. **FIFO Depth & Instruction Memory Capacity:**
   - **Doubled FIFOs (`FIFO_DEPTH=16`, `FIFO_PTR_W=4`):** Enables lossless single-burst 14-delta wire capture with zero Lane 0 reset.
   - **256 × 32-bit words per lane** (`5 × 1 KiB = 5 KiB` total across 5 lanes using 5× `RM_IHPSG13_1P_256x32_c2_bm_bist` macros).
4. **Factored Single-XOR Universal CRC (`reflect=0/1`):**
   - `src/chronos_crc32.sv` supports **both** MSB-first and LSB-first reflected GF(2) polynomials across widths `1..32` — including standard Modbus RTU `0xA001`, Maxim 1-Wire `0x8C`, and IEEE 802.3 `0xEDB88320` — at `−36.75%` cells / `−30.33%` area vs. the unfactored two-path design.
5. **No Sub-Cycle Output Edges:**
   - Edges are strictly aligned to the synchronous `clk` period (no DDR/phase-interpolated sub-cycle delay lines). At `60 MHz` that is `16.7 ns` edge granularity (`10.6 ns` at typ `F_max`).

## 4. What Is Proved vs. What Is Not Proved

| Claim / Property | Status | Exact Evidence / Tool | Honest Boundary / Caveat |
|---|---|---|---|
| **ISA encoding, 16-opcode safety, Meta-Lane non-interference, factored CRC, CellForge `sg13cmos5l` kernels, 4-state Mealy + glitch rejection, NCO phase conservation, SuperOpt, branching ∀b timing** | **PROVED** | **436 Lean 4 theorems** dual-checked by `pluplu-clang` (`277.1 ms`) + `aitp` (`518.5 ms`) (`0` `sorryAx`, `0` `ofReduceBool`, `0` `trustCompiler`, `0` `native_decide`) | Proves the formal Lean model & generated firmware timing certificates; RTL equivalence is checked separately via SBY + Verilator lockstep + GL. |
| **5-lane hot-swap isolation, Meta-Lane DMA protection, global OD clamp, trap hi-Z, sticky RLC, 32-width MSB+refl GF(2) CRC, FIFO-16 ordering, Host SPI write-gate, symbolic ISA miter, full-chip `tt_um_chronos` top** | **PROVED (RTL)** | **48/48 SymbiYosys (SBY) formal tasks** (`18/18` suites, `bitwuzla` BMC/cover + `rIC3` k-induction) on frozen `src/*.sv` + `formal/sby/wrappers/` | Bounded depth / k-induction proves module-level and full-chip port-level RTL invariants; SRAM cell internals are modeled abstractly. |
| **External wire-format decode (`tcpdump` + pure Python)** | **VERIFIED (Independent)** | Apple `/usr/sbin/tcpdump -nn -vvv -e -r docs/results/chronos_10baset_capture.pcap` cleanly decodes raw Manchester-demodulated `IEEE 802.3 + IPv4 + ICMP` (42B, `0xb1a8127e`) and `UDP` (54B, `0x974c4986`), zero bad cksum | Digital Verilated pin capture demodulated into standard `.pcap`; no physical magnetics/PHY yet. |
| **CellForge micro + macro `chronos_crc32` benchmark** | **VERIFIED (Yosys/ABC + SAT)** | `docs/results/cellforge_benchmark.json`: `6/6` micro kernels match ABC (`14c / 128.82 µm²`, `SAT=PASS`) + macro `chronos_crc32` **`351→222` cells (`−36.75%`), `3,392.78→2,363.86 µm²` (`−30.33%`), `SAT=PASS`** | Micro 6-kernel DAG search matches ABC optimal area (`0.0%`); the major real-silicon win comes from the algebraic single-XOR factoring verified in Lean 4. |
| **Two-tier protocol portfolio (`39` Flagships + `73` Archive)** | **VERIFIED (Sim)** | **`39` Tier-1 Flagship firmwares** + `73` Tier-2 Archive demos (some time-scaled for compact cycle budgets, honestly disclosed in [`protocol_portfolio.md`](protocol_portfolio.md)) — **`30/30` BFM suites (`0` edge-only)** + **`6/6` interop** + **`2,500/2,500` fault stress** + **`103/103` mutants** + **`689,152`-check Atlas** | Simulation covers exercised scenarios and randomized seeds, not every reachable state of a 5-lane chip simultaneously. |
| **Gate-level & Post-PnR physical correctness** | **SIGNED OFF** | Flat 5-metal GDS (`0` DRT/KLayout DRC, `0` Ant, `0` Netgen LVS `36,513` devs / `36,307` nets), TT Precheck **PASS**, **`8/8` module EQY**, **`9/9` local GL tests** (`132,144` cycles in `0.946 s` = `139.62 kcycles/s`, incl. Zero-Host Meta-Lane Test 9) | Full-chip flat Yosys `equiv_induct` timed out (150 s) on the renamed post-P&R netlist; RTL↔gate coverage therefore uses 8/8 module EQY + 9/9 post-P&R GL sim + Netgen LVS. |
| **Clock domain crossing & reset structure** | **VERIFIED (Structural)** | `scripts/cdc_check.py`: `4,004` DFFs, `5` SRAMs, `0` latches, `4,009/4,009` `.CLK/.A_CLK` on `504` CTS nets, **full 2-FF sync on all 16 protocol inputs** + 2/3-FF Host SPI sync | Structural check verifies topology & synchronizer depth; analog metastability MTBF still depends on external transition rates and supply voltage. |
| **Turnkey FPGA synthesis (ECP5 / Artix-7)** | **SYNTH ONLY** | `scripts/synth_fpga_check.sh` (Yosys `synth_ecp5 -abc9`): **`5 DP16KD`, `14,203 LUT4`, `2,966 TRELLIS_FF`, `401 CCU2C`, `0` problems (`14.53 s`)** | **No physical FPGA / RP2350 / logic-analyzer bench capture yet.** Explicitly disclosed as synthesis + RTL/GL simulation only. |
| **Two-way live Ethernet ping / USB host enumeration on real wire** | **NOT DONE** | Digital loopback/BFM/interop verified | Digital BFM verification only; no physical magnetics, PHY, or live OS USB host tested yet. |
