# Chronos-5 Physical Limits, 3-Corner Pin Timing & Honest Proof Boundary

> Every timing, skew, and power figure below is extracted directly from the post-RCX flat 5-metal signoff reports in `runs/wokwi/59-openroad-stapostpnr/` by [`scripts/extract_3corner_skew.sh`](../scripts/extract_3corner_skew.sh) into [`docs/results/pin_timing_3corner.json`](results/pin_timing_3corner.json). Zero estimated or hand-edited numbers.

## 1. Three-Corner Post-RCX Signoff Summary (`tt_um_chronos`, IHP SG13CMOS5L)

| Metric | Slow (`nom_slow_1p08V_125C`) | Typical (`nom_typ_1p20V_25C`) | Fast (`nom_fast_1p32V_m40C`) |
|---|---:|---:|---:|
| **PVT** | 1.08 V, 125 °C (SS) | 1.20 V, 25 °C (TT) | 1.32 V, −40 °C (FF) |
| **Post-RCX `F_max`** | **54.5670 MHz** | **88.3029 MHz** | **135.9944 MHz** |
| **Total Power** | **10.952 mW** | **13.800 mW** | **17.214 mW** |
| Sequential / Clock / Comb / Macro | 6.984 / 3.499 / 0.190 / 0.279 mW | 8.721 / 4.488 / 0.233 / 0.358 mW | 10.573 / 5.764 / 0.298 / 0.578 mW |
| **Clock Cap (`clk`)** | 0.3020 pF | 0.3034 pF | 0.3052 pF |
| **Clock Tree Min / Max Rise** | 1,675.63 / 1,905.16 ps | 1,121.15 / 1,298.61 ps | 763.44 / 953.01 ps |
| **Setup / Hold Clock Skew** | 580.40 / −543.22 ps | 537.67 / −404.65 ps | 519.72 / −330.32 ps |
| **Worst Input Setup / Hold (`clk↑`)** | 0.29 / 1,595.50 ps | −69.71 / 1,076.32 ps | −115.16 / 785.10 ps |

## 2. Registered Output-FF Evidence & Pin-to-Pin Output Skew (`ps`-Exact)

Every external output pin (`uo_out[7:0]`, `uio_out[7:0]`, and `uio_oe[7:0]` — all **24 pins**) is driven directly by flip-flops clocked on `posedge clk` in `src/chronos_pin_matrix.sv` (line 132), with zero combinational logic between the final FF Q-pin and the macro boundary. That eliminates protocol-dependent output glitching and keeps pin-to-pin skew strictly bounded by clock-tree + local wire RC mismatch.

### Nominal Output Load (`0.039 pF`) — Pin-to-Pin Arrival Range & Skew

| Output Bus | Pins | Slow Rise Min–Max (Skew) | Slow Fall Min–Max (Skew) | Typ Rise Min–Max (Skew) | Typ Fall Min–Max (Skew) | Fast Rise Min–Max (Skew) | Fast Fall Min–Max (Skew) |
|---|---:|---:|---:|---:|---:|---:|---:|
| **`uo_out[7:0]`** | 8 | 2,184.12–2,400.03 (**215.91 ps**) | 2,157.64–2,342.14 (**184.50 ps**) | 1,451.75–1,658.47 (**206.72 ps**) | 1,427.80–1,623.77 (**195.97 ps**) | 1,025.53–1,236.69 (**211.16 ps**) | 1,014.57–1,228.06 (**213.49 ps**) |
| **`uio_out[7:0]`** | 8 | 2,185.82–2,476.71 (**290.89 ps**) | 2,158.50–2,423.13 (**264.63 ps**) | 1,457.29–1,724.09 (**266.80 ps**) | 1,432.56–1,688.30 (**255.74 ps**) | 1,033.05–1,302.18 (**269.13 ps**) | 1,021.65–1,294.04 (**272.39 ps**) |
| **`uio_oe[7:0]`** | 8 | 2,178.52–2,484.97 (**306.45 ps**) | 2,150.51–2,428.41 (**277.90 ps**) | 1,453.61–1,735.97 (**282.36 ps**) | 1,428.07–1,709.99 (**281.92 ps**) | 1,031.68–1,323.55 (**291.87 ps**) | 1,019.64–1,322.27 (**302.63 ps**) |
| **All 24 Outputs** | 24 | 2,178.52–2,484.97 (**306.45 ps**) | 2,150.51–2,428.41 (**277.90 ps**) | 1,451.75–1,735.97 (**284.22 ps**) | 1,427.80–1,709.99 (**282.19 ps**) | 1,025.53–1,323.55 (**298.02 ps**) | 1,014.57–1,322.27 (**307.70 ps**) |

### Heavy Output Load (`0.108 pF`) — Skew Load-Invariance Check

Under a 2.77× heavier load (`0.108 pF`), absolute clock-to-Q increases by ~121–299 ps depending on corner, while **pin-to-pin skew changes by ≤ 0.04 ps**:

| Corner | All-24 Rise Skew @ `0.039 pF` | All-24 Rise Skew @ `0.108 pF` | All-24 Fall Skew @ `0.039 pF` | All-24 Fall Skew @ `0.108 pF` |
|---|---:|---:|---:|---:|
| Slow (`1.08 V, 125 °C`) | 306.45 ps | 306.49 ps | 277.90 ps | 277.91 ps |
| Typ (`1.20 V, 25 °C`) | 284.22 ps | 284.20 ps | 282.19 ps | 282.19 ps |
| Fast (`1.32 V, −40 °C`) | 298.02 ps | 298.02 ps | 307.70 ps | 307.70 ps |

## 3. Architectural & Silicon Physical Limits

1. **Clock Frequency Ceiling vs. Protocol Targets:**
   - **Slow corner (`1.08 V, 125 °C`):** `54.5670 MHz`. Protocols targeting **50 MHz** (e.g., `rmii_100m_rx_match` = 100 Mb/s RMII @ 50 MHz) and **48 MHz** (e.g., `usb_fs_12m_tx` = 12 Mb/s USB-FS @ 48 MHz, `usb_ls_*` @ 48 MHz) close cleanly across **all 3 corners** including SS 125 °C!
   - **Typical corner (`1.20 V, 25 °C`):** `88.3029 MHz`. The 60 MHz baseline protocol suite (UART 1 Mbaud, 10BASE-T, CAN, I²C, WS2812B, etc.) has `+47%` headroom at TT 25 °C and `+127%` at FF −40 °C, but relies on typical silicon or scaling `clock_hz` down to `50 MHz` under worst-case SS 125 °C.
   - **Tiny Tapeout Package/Board I/O Limit:** The ASIC core closes at `54.57–135.99 MHz`, whereas external Tiny Tapeout PCB/RP2040/carrier-board pad capacitance and bondwire inductance will limit actual off-chip single-ended toggle rates below internal core `F_max`.
2. **Input Synchronization Depth (Latency vs. MTBF Tradeoff):**
   - **Host SPI (`src/chronos_host_spi.sv`):** Uses **2/3-FF synchronizers** on asynchronous `spi_cs_n`, `spi_sck`, and `spi_mosi` to safely cross from the host microcontroller clock domain.
   - **Protocol Pins (`src/chronos_pin_matrix.sv`):** Uses a **1-FF input register** (`ui_sync_q`, `uio_sync_q`) on `ui_in`/`uio_in` to preserve deterministic 1-cycle latency for tight turnarounds (e.g., USB/SWD/RMII). This reduces MTBF headroom compared with a 2-FF synchronizer when sampling truly asynchronous external signals near the setup/hold aperture.
3. **Instruction Memory Capacity:**
   - **256 × 32-bit words per lane** (`5 × 1 KiB = 5 KiB` total across 5 lanes using 5× `5L_256x32_F8` SRAM macros). Zero external instruction fetch penalty, zero bubbles, but protocols requiring >256 instructions of control logic must stream payload data via the Host TX/RX FIFOs or chain two lanes across the crossbar.
4. **No Sub-Cycle Output Edges:**
   - Edges are strictly aligned to the synchronous `clk` period (no DDR/phase-interpolated sub-cycle output placement). At `50 MHz` that is `20 ns` edge granularity; at `88.3 MHz` typical `F_max` it is `11.3 ns`.
5. **Pin Allocation & Open-Drain Sharing:**
   - Normal mode dedicates `ui_in[2:0]` + `uo_out[1:0]` (5 pins) to Host SPI + `IRQ_N`, leaving 19 pins for protocols (`pin_reclaim = 1` releases all 24 pins for autonomous host-disconnected operation).
   - Hardware open-drain clamping (`safe_uio_out = cand_uio_out & ~cand_uio_od`) protects bidirectional `uio[7:0]` pads against driving strong high when `od_mask_q` is set.

## 4. What Is Proved vs. What Is Not Proved

| Claim / Property | Status | Exact Evidence / Tool | Honest Boundary / Caveat |
|---|---|---|---|
| **ISA encoding, field bounds, 16 opcode round-trips, zero-bubble loop & timing algebra** | **PROVED** | **333 Lean 4 theorems** dual-checked by `pluplu-clang` + `aitp` (`0` `sorryAx`, `0` `ofReduceBool`, `0` `trustCompiler`, `0` `native_decide`) | Proves the formal Lean model & generated firmware timing certificates; RTL equivalence is checked separately via SBY + Verilator lockstep + GL. |
| **5-lane hot-swap isolation, global OD clamp, trap hi-Z, sticky RLC, 32-width GF(2) CRC, FIFO ordering, Host SPI write-gate** | **PROVED (RTL)** | **41/41 SymbiYosys (SBY) formal tasks** (`bitwuzla` BMC/cover + `rIC3` k-induction) on frozen `src/*.sv` + `formal/sby/wrappers/` | Bounded depth / k-induction proves module-level RTL invariants; SRAM cell internals are modeled abstractly. |
| **Full-chip functional parity (108 FWs, 0 edge-only checks)** | **VERIFIED (Sim)** | Verilated `tt_um_chronos` + Rust golden lockstep (`29/29` BFM suites, `108` FWs, `0` edge-only checks) + `2,500`-case fault stress + `63/63` mutation tests | Simulation covers exercised scenarios and randomized seeds, not every reachable state of a 5-lane chip simultaneously. |
| **Gate-level & Post-PnR physical correctness** | **SIGNED OFF** | Flat 5-metal GDS (`0` DRT/KLayout DRC, `0` Ant, `0` Netgen LVS `31,516` devs / `31,300` nets), TT Precheck PASS, Cloud GL test PASS (`8/8` local GL test + CI `gl_test`) | Standard open-source PDK/OpenROAD/Netgen/KLayout signoff; does not cover silicon process defects or analog ESD/pad-ring parasitics beyond the macro `.lib`/`.sdf`. |
| **3-corner timing, power & pin-to-pin skew** | **MEASURED** | OpenROAD post-RCX `.lib`/`.rpt` (`54.57 / 88.30 / 135.99 MHz`, `10.95 / 13.80 / 17.21 mW`, `284.2 r / 282.2 f ps` typ all-24 skew @ 39 fF) | Static timing assumes ideal TT carrier supply & specified `.sdc` constraints; real PCB/wirebond loading shifts absolute delays (skew remains load-invariant). |
| **Physical FPGA bench hardware run** | **NOT DONE** | *No physical FPGA / logic-analyzer bench capture yet* | Disclosed explicitly: verification is currently 100% digital (formal Lean + SBY + Verilator + GL + Cloud CI GDS/Precheck). FPGA bring-up & post-tapeout silicon bench are planned follow-ups. |
| **Asynchronous external-pin metastability freedom** | **NOT PROVED** | `scripts/cdc_check.py` verifies `3,221` DFFs, `0` latches, single clock domain, `3,226/3,226` CTS pins | Protocol input pins use a 1-FF sync stage for minimum latency (unlike the 2/3-FF Host SPI sync). |
| **Two-way live Ethernet ping / USB host enumeration on real wire** | **NOT DONE** | Loopback/BFM compliance verified (`10BASE-T`, `USB-LS`, `USB-FS`, `RMII 100M`, `i2c_auto_target`) | Digital BFM verification only; no physical magnetics, PHY, or live OS USB host tested yet. |
