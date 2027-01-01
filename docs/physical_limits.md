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

## 3. Honest Limitations & Disclosures

1. **No physical FPGA or RP2350 bench capture yet:** Turnkey Lattice ECP5 synthesis (`synth_ecp5 -abc9`: `5 DP16KD`, `7,596 LUT4`, `2,616 TRELLIS_FF`, `0` problems, `6.89 s`) and C99/MicroPython Host SDKs are verified in **synthesis + Verilated RTL + post-PnR gate-level sim**, not on a physical FPGA board or external peripheral bench.
2. **Integer-cycle edge resolution:** At `60 MHz`, edge step is `16.7 ns` (no sub-cycle delay lines).
3. **No demo video yet & placeholder `info.yaml` metadata:** `author` and `discord` remain placeholders until supplied by the team.
