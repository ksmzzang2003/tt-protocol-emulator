# Chronos-7 Physical Limits, Timing Closure & Honest Disclosures

All physical metrics come directly from the frozen **5-metal IHP `ihp-sg13cmos5l`** signoff run (`CLOCK_PERIOD = 13.5 ns`, `PL_TARGET_DENSITY_PCT = 60`, `16m 17s` total wall-clock — [`results/chronos_min_signoff.json`](results/chronos_min_signoff.json), [`results/pin_timing_3corner.json`](results/pin_timing_3corner.json)).

## 1. Post-RCX 3-Corner Timing & Power

| Corner (PVT) | $f_{\max}$ | Setup Slack @ `13.5 ns` | Hold Slack | Setup Clk Skew | `uio` Pin Skew @39 fF | Power @ `13.5 ns` |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| **Slow (`1.08 V / 125 °C`)** | **`75.4772 MHz`** | `+0.2510 ns` | `+0.2877 ns` | `524.5 ps` | `88.6r / 78.6f ps` | `18.77 mW` |
| **Typ (`1.20 V / 25 °C`)** | **`119.9612 MHz`** | `+5.1640 ns` | `+0.1568 ns` | `402.4 ps` | `76.8r / 63.4f ps` | `23.67 mW` |
| **Fast (`1.32 V / −40 °C`)** | **`181.4148 MHz`** | `+7.9878 ns` | `+0.0852 ns` | `399.6 ps` | `63.1r / 56.8f ps` | `29.46 mW` |

- **Zero** setup violations and **zero** hold violations across all 3 PVT corners.
- **Closes `60 MHz` nominal at worst-case PVT (`1.08 V / 125 °C`) with `+15.48 MHz` margin** (eliminating Chronos-5/6's slow-corner shortfall below `60 MHz`).

## 2. Signoff Area, Routing & Verification Gates

- **Stdcells:** `28,210` (`−22.7%` vs Chronos-6's `36,504`) · **DFFs:** `3,654` · **SRAM macros:** `5` (`RM_IHPSG13_1P_256x32_c2_bm_bist`) · **Diodes:** `190`
- **Core / stdcell utilization:** `56.35% / 45.10%` (`stdcell area = 433,306 µm²`, `macro area = 247,442 µm²`)
- **Wirelength / Vias:** `1.677 m` (`−31.0%` vs Chronos-6) / `201,236` (`−31.4%` vs Chronos-6)
- **Gates:** `0` DRT DRC · `0/0` Antenna nets/pins · KLayout DRC **PASS (`160.29 s`)** · Netgen LVS **PASS (`28,219 == 28,219` devs / `28,200 == 28,200` nets)** · Official TT Precheck **PASS**
- **Structural CDC & Reset:** **PASS** — 1 clock (`clk`), 1 async reset (`rst_n`), `3,654` DFFs, `0` latches, `3,659/3,659` `.CLK/.A_CLK` on `459` CTS nets, full **2-FF sync on all 16 protocol inputs** (`ui_in[7:0]`, `uio_in[7:0]`) + 2-FF/3-FF Host SPI sync.

## 3. Zero-Dollar Silicon-Physics Verification Highlights

See full tables & methodology in [`silicon_physics_verification.md`](silicon_physics_verification.md):

- **6-corner PVT (`OpenSTA 3.1.0`):** Exact `1.2 V` rail passes all 3 corners (`75.48 / 119.96 / 181.42 MHz`, `WNS@60M = +3.42 / +8.33 / +11.15 ns`, `P = 18.80 / 23.70 / 29.50 mW`); `1.5 V` stdcell logic-path headroom reaches `117.35 / 178.98 / 248.55 MHz`.
- **OCV & jitter limits:** Passes `±10%` thermal-gradient OCV (`71.74 MHz`, `FF hold = +0.0518 ns`), fails `±15%` (`FF hold = −0.0477 ns`); tolerates `3.50 ns` setup uncertainty at `SS @ 60 MHz` (`+0.1676 ns`), fails `4.00 ns`.
- **2-FF sync metastability MTBF:** Post-RCX `t_res = 10.7907 ns` (`SS`) / `12.9187 ns` (`TT`) / `14.1073 ns` (`FF`) → `log10(MTBF_yr) = 13.16..104.29` at `SS`, `60 MHz / 10 MHz` async.
- **4-corner post-PnR SDF (`iverilog 13.0 -gspecify`):** `0` SDF errors, `0` X-glitches, `0` OD violations across `60 MHz` SS/TT/FF + `74.07 MHz` SS (`t_co = 1,430.0 > 890.0 > 580.0 ps` rise, `1,420.0 > 890.0 > 580.0 ps` fall).
- **Analog-channel physical stress lab (`1,232,458` post-PnR GL cycles, `7.13 s`):** **`7/7` tests + `3/3` negative controls PASS** (`±2%` thermal drift UART RX, 3 RC corners + `120c` I²C clock stretch, `16/16` jitter/metastability phases, `256/256` EMI spikes rejected, 100 m Cat5 UDP+ICMP decoded by macOS `/usr/sbin/tcpdump`, `300,000`-cycle 5-lane soak with `0` jitter/errors/contention, `16/16` async brownout resets + `trap(0xE2)` Hi-Z).

## 4. Honest Limitations & Disclosures

1. **No physical FPGA or RP2350 bench capture yet:** Turnkey Lattice ECP5 synthesis (`synth_ecp5 -abc9`: `5 DP16KD`, `7,596 LUT4`, `2,616 TRELLIS_FF`, `0` problems, `6.89 s`), C99/MicroPython Host SDKs, and the zero-dollar silicon-physics lab are verified in **foundry models + Verilated RTL + post-PnR gate-level sim**, not on a physical FPGA board or external peripheral bench.
2. **Integer-cycle edge resolution:** At `60 MHz`, edge step is `16.7 ns` (no sub-cycle delay lines).
3. **Simulation scope notes:** `iverilog -gspecify` omits `65,271` top-level `INTERCONNECT` lines and `5` SRAM blocks due to simulator limits (covered exhaustively by `OpenSTA 3.1.0` on `tt_um_chronos.nom.spef`), and PCB capacitive loads (`0.006–30 pF`) are measured on digital core output buffers (real TT pads buffer external PCB loads).
4. **Demo video & `info.yaml` metadata:** Completed on `chronos-7` ([`chronos7-demo.mp4`](chronos7-demo.mp4), 94.7 s; author/title/Discord populated in `info.yaml`).
