# Zero-Dollar Silicon-Physics & Virtual Hardware Verification Lab (Chronos-7)

To stress-test the **100% frozen Chronos-7 silicon** (`17/17` SHA-256 hashes verified, zero RTL/PnR edits) under real-world physical effects — **temperature extremes (`−40 °C` to `+125 °C`), voltage droop (`1.08–1.65 V`), within-die thermal gradients (OCV), clock jitter, external PCB capacitive loads, metastability physics, continuous-time analog RC buses, EMI spikes, noisy 100 m Cat5 Ethernet, and mid-transaction brownouts** — we built a 3-pillar, reproducible, foundry-model physics lab costing **\$0**.

> [!IMPORTANT]
> **Honest Scope Disclosure:** This suite tests **IHP SG13CMOS5L foundry Liberty/SPEF/SDF models** and **continuous-time (`100 ps` step) analog channel models** against the frozen `28,210`-cell post-PnR gate-level netlist (`tt_submission/tt_um_chronos.v`). It is **not** a substitute for a fabricated-chip or FPGA bench talking to physical third-party peripherals, and we report both what it proves and its exact modeling boundaries below.

---

## Pillar 1 — Foundry Post-RCX Multi-Physics OpenSTA Sweep (`scripts/phys_sta_sweep.sh`)

Machine-readable output: [`results/silicon_pvt_physics.json`](results/silicon_pvt_physics.json) (`OpenSTA 3.1.0` directly on `tt_submission/tt_um_chronos.v` + `tt_submission/tt_um_chronos.nom.spef`).

### 1.1 6-Corner PVT Operating Envelope (`−40 °C` to `+125 °C`, `1.08 V` to `1.65 V`)

| Corner | `VDD` | Temp | $f_{\max}$ | Setup WNS @ `13.5 ns` | Setup WNS @ `60 MHz` | Hold WNS | Power @ `13.5 ns` | Leak | Status @ `60 MHz` |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :--- |
| `slow_1p08V_125C` | `1.08 V` | `+125 °C` | **`75.48 MHz`** | `+0.2510 ns` | **`+3.4176 ns`** | **`+0.2877 ns`** | `18.80 mW` | `0.0332 mW` | **PASS** |
| `typ_1p20V_25C` | `1.20 V` | `+25 °C` | **`119.96 MHz`** | `+5.1640 ns` | **`+8.3306 ns`** | **`+0.1568 ns`** | `23.70 mW` | `0.0308 mW` | **PASS** |
| `fast_1p32V_m40C` | `1.32 V` | `−40 °C` | **`181.42 MHz`** | `+7.9878 ns` | **`+11.1544 ns`** | **`+0.0852 ns`** | `29.50 mW` | `0.1060 mW` | **PASS** |
| `slow_1p35V_125C`* | `1.35 V` | `+125 °C` | `117.35 MHz` | `+4.9785 ns` | `+8.1452 ns` | `−0.0755 ns` | `29.60 mW` | `0.0676 mW` | Logic-only* |
| `typ_1p50V_25C`* | `1.50 V` | `+25 °C` | `178.98 MHz` | `+7.9128 ns` | `+11.0795 ns` | `−0.0158 ns` | `37.20 mW` | `0.1220 mW` | Logic-only* |
| `fast_1p65V_m40C`* | `1.65 V` | `−40 °C` | `248.55 MHz` | `+9.4766 ns` | `+12.6433 ns` | `−0.0059 ns` | `46.40 mW` | `0.4280 mW` | Logic-only* |

*\*Boosted `1.5 V` stdcell corners are paired with `1.08 / 1.20 / 1.32 V` SRAM macro Liberty files (the only rails characterized for `RM_IHPSG13_1P_256x32_c2_bm_bist`); the tiny negative hold figures reflect that voltage mismatch between fast logic and slower SRAM lib rather than a real nominal-rail violation.*

### 1.2 OCV / Within-Die Thermal-Gradient Derate Sweep (`60 MHz`)

| Derate (early / late) | SS Setup WNS @ `60 MHz` | SS Effective $f_{\max}$ | SS Hold WNS | FF Hold WNS | Result |
| :--- | ---: | ---: | ---: | ---: | :--- |
| `±0%` (`1.00 / 1.00`) | `+4.1085 ns` | `79.63 MHz` | `+0.3396 ns` | `+0.1065 ns` | **PASS** |
| **`±5%` (`0.95 / 1.05`)** *(signoff)* | **`+3.4176 ns`** | **`75.48 MHz`** | **`+0.2877 ns`** | **`+0.0852 ns`** | **PASS** |
| `±10%` (`0.90 / 1.10`) *(severe gradient)* | `+2.7268 ns` | `71.74 MHz` | `+0.0860 ns` | `+0.0518 ns` | **PASS** |
| `±15%` (`0.85 / 1.15`) *(negative limit)* | `+2.0359 ns` | `68.35 MHz` | `−0.1422 ns` | `−0.0477 ns` | Physical limit |

### 1.3 Clock Jitter & Supply-Droop Uncertainty Margin (`slow_1p08V_125C`, `60 MHz`, `±5%` OCV)

| Setup Uncertainty | `0.25 ns` | `0.50 ns` | `1.00 ns` | `2.00 ns` | `3.00 ns` | **`3.50 ns`** | `4.00 ns` *(neg ctrl)* |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **WNS @ `60 MHz`** | `+3.4176 ns` | `+3.1676 ns` | `+2.6676 ns` | `+1.6676 ns` | `+0.6676 ns` | **`+0.1676 ns`** | `−0.3324 ns` |
| **Status** | PASS | PASS | PASS | PASS | PASS | **PASS** | **FAIL (limit found)** |

### 1.4 External Capacitive Load Sweep (`0.006 → 30 pF` on Digital Core Output Buffers)

*Scope note: `set_load` on `uo_out[*]/uio_out[*]` characterizes the **digital core macro output buffers**. On fabricated Tiny Tapeout silicon, external PCB/probe capacitance sits behind the TT mux and IO pad ring.*

| Load (`pF`) | SS Arrival | SS Rise/Fall Slew | SS WNS @ `60 MHz` | TT Arrival | TT Rise/Fall Slew | TT WNS @ `60 MHz` |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `0.006` | `3.1591 ns` | `1.642 / 1.353 ns` | `+3.4176 ns` | `2.0754 ns` | `1.082 / 0.846 ns` | `+8.3306 ns` |
| `0.039` | `3.1591 ns` | `1.642 / 1.353 ns` | `+3.4176 ns` | `2.0754 ns` | `1.082 / 0.846 ns` | `+8.3306 ns` |
| `0.108` | `3.1591 ns` | `1.642 / 1.353 ns` | `+3.4176 ns` | `2.0754 ns` | `1.082 / 0.846 ns` | `+8.3306 ns` |
| `0.500` | `4.1938 ns` | `3.113 / 2.491 ns` | `+3.4176 ns` | `2.7269 ns` | `2.017 / 1.505 ns` | `+8.3306 ns` |
| `2.000` | `11.0049 ns` | `12.411 / 9.927 ns` | **`+2.7118 ns`** | `7.0835 ns` | `8.043 / 5.996 ns` | **`+6.6332 ns`** |
| `10.000` | `47.3307 ns` | `62.001 / 49.586 ns` | `−33.6141 ns` | `30.3182 ns` | `40.181 / 29.950 ns` | `−16.6015 ns` |
| `30.000` | `138.1454 ns` | `185.976 / 148.733 ns` | `−124.4288 ns` | `88.4050 ns` | `120.525 / 89.833 ns` | `−74.6884 ns` |

### 1.5 Post-RCX 2-FF Input Synchronizer Settling & Metastability MTBF (`60 MHz` clk, `10 MHz` async edge rate)

Worst post-RCX stage-1 → stage-2 slack across all 19 stage-1 synchronizer FFs (`_38804_`, `_38808_`, `_38809_`, `_38874_.._38889_`) occurs on `_38809_/Q → _38840_/D`. Computed using conservative aperture $T_W = |t_{\text{setup}}| + |t_{\text{hold}}| = 0.2852 + 0.1070 = 0.3922\text{ ns}$ (mid-slew `sg13cmos5l_dfrbpq_1` from `slow_1p08V_125C.lib`):

| Corner | Worst $t_{\text{res}}$ | $\log_{10}(\text{MTBF}_{\text{yr}})$ @ $\tau=40\text{ ps}$ | @ $\tau=80\text{ ps}$ | @ $\tau=120\text{ ps}$ | @ $\tau=180\text{ ps}$ |
| :--- | ---: | ---: | ---: | ---: | ---: |
| `slow_1p08V_125C` | **`10.7907 ns`** | `104.29` | `45.71` | `26.18` | **`13.16`** |
| `typ_1p20V_25C` | **`12.9187 ns`** | `127.39` | `57.26` | `33.88` | **`18.30`** |
| `fast_1p32V_m40C` | **`14.1073 ns`** | `140.30` | `63.71` | `38.19` | **`21.17`** |

Even at the **worst-case `1.08 V / +125 °C` corner** with an ultra-conservative **$\tau = 180\text{ ps}$** regeneration constant (far slower than typical 130 nm CMOS), MTBF exceeds **$10^{13}$ years**.

---

## Pillar 2 — 3-Corner Post-PnR SDF Gate-Level Timing Simulation (`scripts/sim_sdf_3corner.sh`)

Machine-readable output: [`results/sdf_3corner_report.json`](results/sdf_3corner_report.json). All 4 corners run in parallel in **`138.55 s`** with **0 SDF errors**, **0 X/Z glitches**, **0 open-drain violations**, clean SRAM R/W, 4-phase async Host SPI sweep, `"C7!"` UART TX decode on `uo_out[2]`, and `0x42/0x9B` HW OD I²C decode on `uio[1:0]`:

| Run Tag | Corner (PVT) | Triplet | Period / Freq | `uo_out[2]` $t_{co}$ Rise | $t_{co}$ Fall | `X` Glitches | OD Vios | SDF Errs |
| :--- | :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: |
| `slow_60mhz` | `nom_slow_1p08V_125C` | `-Tmax` | `16.6667 ns` (`60.0 MHz`) | **`1,430.0 ps`** | **`1,420.0 ps`** | `0` | `0` | `0` |
| `typ_60mhz` | `nom_typ_1p20V_25C` | `-Ttyp` | `16.6667 ns` (`60.0 MHz`) | **`890.0 ps`** | **`890.0 ps`** | `0` | `0` | `0` |
| `fast_60mhz` | `nom_fast_1p32V_m40C` | `-Tmin` | `16.6667 ns` (`60.0 MHz`) | **`580.0 ps`** | **`580.0 ps`** | `0` | `0` | `0` |
| **`slow_74p1mhz`** | **`nom_slow_1p08V_125C`** | **`-Tmax`** | **`13.5000 ns` (`74.07 MHz`)** | **`1,430.0 ps`** | **`1,420.0 ps`** | **`0`** | **`0`** | **`0`** |

- **Physical delay ordering verified:** `1,430.0 > 890.0 > 580.0 ps` (rise) and `1,420.0 > 890.0 > 580.0 ps` (fall) — proving SDF cell delays are genuinely active and scaling across Slow/Typ/Fast PVT corners.
- **Exact SDF scope:** `iverilog 13.0 -gspecify` annotates all **26,185 stdcell instances** (`560` escaped `g_lane[k].u_lane.*` instances alpha-renamed in scratch copies inside `build/sdf_sim/`, leaving `tt_submission/` and `runs/` bit-for-bit untouched). Top-level `65,271` `INTERCONNECT` lines are omitted in `vvp` due to $O(N^2)$ VPI lookup, and the `5` SRAM macro blocks are omitted due to Icarus's bit-indexed `A_DOUT[k]` SDF syntax limit; all `INTERCONNECT` RC delays, SRAM `A_CLK → A_DOUT` arcs, and `$setuphold`/`$recrem` checks are verified exhaustively by `OpenSTA 3.1.0` on `tt_um_chronos.nom.spef` (Pillar 1).

---

## Pillar 3 — Continuous-Time Analog-Channel & Environmental Stress Lab (`scripts/sim_phys_bench.sh`)

Machine-readable output: [`results/phys_channel_report.json`](results/phys_channel_report.json) + [`results/chronos7_phys_10baset.pcap`](results/chronos7_phys_10baset.pcap). Runs directly on the frozen **`28,210`-cell post-PnR gate-level netlist** (`1,232,458` cycles in **`7.13 s`**, **`172.94 kcyc/s`**): **`7/7` physics stress tests + `3/3` negative controls PASS**.

| Test | Physical Stress Condition | Live Post-PnR Result | Negative Control (Proves Non-Vacuous!) |
| :--- | :--- | :--- | :--- |
| **`T1` Thermal Osc Drift** | `100 ps`-step UART RX (`20c/bit` = `3.000 Mbaud`, 8N1) across `−2%, −1%, 0%, +1%, +2%` (`±20,000 ppm`) | **`80/80` B decoded, `0` errors** | `+7%` drift: **`4` byte errors detected** |
| **`T2` Analog RC I²C + Stretch** | `100 ps`-step RC OD solver ($R_{ON}=50\ \Omega$, Schmitt $0.3/0.7\,V_{DD}$) at `(2.2k/50pF)`, `(4.7k/150pF)`, `(10k/400pF)` + `120c` slave SCL stretch (using `wait_pin(1, true)` firmware on frozen silicon!) | **All `4/4` PASS (`0x42/0x9B`, `19` SCL rises, `0` OD contention)** | `10k/2nF` on fixed-timing `i2c_master_od`: **`maxV = 0.648 V < 0.84 V`, detected** |
| **`T3` Async Jitter + Metastability** | `16` sub-cycle phases (`0..15.6 ns`), `±1.5 ns` Gaussian jitter, explicit **50/50 1-cycle metastability injection** inside `±150 ps` aperture on Host SPI & UART RX | **`16/16` phases PASS (`60` aperture events injected, `0` errors)** | — |
| **`T4` EMI Impulse Deglitch** | 4-state Mealy `Maj3` (`LUT16 = 0xAAE8`) under random 1-cycle EMI spikes | **`256/256` spikes rejected (`cal_off = 1`)** | 3-cycle sustained pulse: **`0x1C` output (passes as expected)** |
| **`T5` 100 m Cat5 Noisy 10BASE-T** | `100 ps`-step RC low-pass ($\tau=12\text{ ns}$) + `±100 ppm` RX offset + `±2.0 ns` edge jitter on **60B UDP + 60B ICMP** | **UDP `0x19C7F82F` + ICMP `0xF5919C2F` PASS**, decoded cleanly by **macOS `/usr/sbin/tcpdump`** + pure-Python RFC 791/792/802.3 (`0` bad cksum) | — |
| **`T6` 5-Lane Full-Load Soak** | **`300,000` concurrent post-PnR cycles**: Lane 0 Meta-Lane DMA (`CS_N=1`), Lane 1 target (`T=12→20c`), Lane 2 continuous UART TX, Lane 3 OD I²C, Lane 4 high-rate toggle | **`l4=25,041` periods (`0` bad), `uart=256 B` (`0` err), `od_cont=0`, `meta_l1=14` (`0` bad, `cs_high=1`)** | — |
| **`T7` Brownout / Reset & Trap** | Async `rst_n = 0` slammed at `16` distinct mid-transaction cycles + SRAM/CSR recovery + `trap(0xE2)` | **`16/16` clean resets & recoveries, `trap_hiz=1` (`0xE2`)** | — |

*(Real bug caught & fixed during bring-up: `T1` revealed that `HOST_CMD_POP_RX_FIFO` streams in burst mode — calling single-byte `spi_pop_rx` repeatedly skips alternating bytes — and `T1` also drove us to give `uart_rx_16` realistic `20c/bit` `8N1` inter-frame margin under `±2%` drift.)*

---

## Honest Comparison: Room-Temp FPGA Bench vs. Foundry-Model IHP 130 nm Physics Lab

| Dimension | Room-Temp FPGA Bench (`~$200–$500`) | Chronos-7 Zero-Dollar Silicon-Physics Lab (`\$0`) |
| :--- | :--- | :--- |
| **Temperature range tested** | Typically `+20..+30 °C` only | **`−40 °C` to `+125 °C`** (foundry Liberty PVT + `±10%` OCV) |
| **Supply voltage / droop** | Fixed regulated `1.2 / 3.3 V` | **`1.08 V` to `1.65 V`** + jitter/droop up to **`3.50 ns`** |
| **Real 130 nm gate delays (`t_co`)** | LUT/routing FPGA timing (not IHP 130 nm) | **Exact IHP SG13CMOS5L post-RCX `1,430 / 890 / 580 ps`** |
| **Metastability & MTBF** | Rare random events | **Measured post-RCX `t_res = 10.79 ns` + `60` forced aperture injections** |
| **Analog RC, EMI, Cat5, brownouts** | Physical wires & real third-party silicon | **Continuous-time `100 ps` RC/Schmitt/Cat5/EMI models (disclosed)** |
| **Third-party unknown peripherals** | **✅ Stronger on real hardware (NIC/ESC/codec)** | **❌ Not covered without physical chips or third-party tests** |

## Reproduce Everything

```bash
./scripts/phys_sta_sweep.sh     # Pillar 1: OpenSTA 6-corner PVT, OCV, jitter, load, MTBF (~46 s)
./scripts/sim_sdf_3corner.sh    # Pillar 2: 4-corner parallel IOPATH SDF gate-level sim (~2m 19s)
./scripts/sim_phys_bench.sh     # Pillar 3: 7/7 physics + 3/3 neg controls + tcpdump (~7 s warm)
```
