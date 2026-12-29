# Chronos v1.0 — Real `ihp-sg13cmos5l` PPA Pareto Sweep Report

**Die Envelope:** Tiny Tapeout `8x4` tiles = `1724.16 × 710.64 µm` = **`1,225,257 µm²`** (`1.225 mm²`)  
**Slow-Corner Liberty:** `sg13cmos5l_stdcell_slow_1p08V_125C.lib` (ABC target `10000 ps` = `100.0 MHz`, `upsize;dnsize`)  
**PDN Alignment Grid:** `FP_PDN_VPITCH = 44.96 µm`, `x = 3.36 + k × 44.96`, `y_bot = 3.78 µm`  
**Macro Halo:** `12.0 µm` per side · **Edge Margin:** `≥ 3.0 µm` (matching official TT `ref/sram-example/config.json`)

| Candidate | Lanes | SRAM (Kbit) | Cells | FFs | Stdcell (µm²) | SRAM (µm²) | Eff. Util (%) | Total Die (%) | ABC Delay (ps) | IF (ns) | EX (ns) | Est. Slow $f_{\max}$ | Status |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| `4L_512x32_F8` | 4 | 64 | 17,369 | 1,973 | 229,063 | 318,880 | 27.1% | 44.7% | 5692 | 9.16 | 8.09 | **109.2 MHz** | OK |
| `4L_512x32_F4` | 4 | 64 | 17,364 | 1,961 | 228,094 | 318,880 | 27.0% | 44.6% | 5748 | 9.16 | 8.15 | **109.2 MHz** | OK |
| `6L_256x32_F8` | 6 | 48 | 25,924 | 2,870 | 339,545 | 296,931 | 40.1% | 51.9% | 5825 | 7.91 | 8.22 | **121.6 MHz** | OK |
| `6L_256x32_F4` | 6 | 48 | 25,720 | 2,852 | 337,633 | 296,931 | 39.8% | 51.8% | 5667 | 7.91 | 8.07 | **124.0 MHz** | OK |
| `6L_512x32_F8` | 6 | 96 | 26,267 | 2,913 | 343,558 | 478,319 | 52.4% | 67.1% | 5838 | 9.16 | 8.24 | **109.2 MHz** | OK |
| `6L_512x32_F4` | 6 | 96 | 26,186 | 2,895 | 342,551 | 478,319 | 52.2% | 67.0% | 5758 | 9.16 | 8.16 | **109.2 MHz** | OK |
| `4L_256x32_F8_2P` | 4 | 40 | 17,185 | 1,952 | 227,186 | 286,436 | 26.1% | 41.9% | 5734 | 7.91 | 8.13 | **122.9 MHz** | OK |

## Metal4-PDN-Aligned Floorplan Coordinates

### `4L_512x32_F8`
- `macro_0` (`1P_512x32`): `location: [3.36, 3.78]`, `orientation: FS` (`416.64×191.34 µm`)
- `macro_1` (`1P_512x32`): `location: [3.36, 515.52]`, `orientation: N` (`416.64×191.34 µm`)
- `macro_2` (`1P_512x32`): `location: [1262.24, 3.78]`, `orientation: FS` (`416.64×191.34 µm`)
- `macro_3` (`1P_512x32`): `location: [1262.24, 515.52]`, `orientation: N` (`416.64×191.34 µm`)

### `4L_512x32_F4`
- `macro_0` (`1P_512x32`): `location: [3.36, 3.78]`, `orientation: FS` (`416.64×191.34 µm`)
- `macro_1` (`1P_512x32`): `location: [3.36, 515.52]`, `orientation: N` (`416.64×191.34 µm`)
- `macro_2` (`1P_512x32`): `location: [1262.24, 3.78]`, `orientation: FS` (`416.64×191.34 µm`)
- `macro_3` (`1P_512x32`): `location: [1262.24, 515.52]`, `orientation: N` (`416.64×191.34 µm`)

### `6L_256x32_F8`
- `macro_0` (`1P_256x32`): `location: [3.36, 3.78]`, `orientation: FS` (`416.64×118.78 µm`)
- `macro_1` (`1P_256x32`): `location: [632.80, 3.78]`, `orientation: FS` (`416.64×118.78 µm`)
- `macro_2` (`1P_256x32`): `location: [1262.24, 3.78]`, `orientation: FS` (`416.64×118.78 µm`)
- `macro_3` (`1P_256x32`): `location: [3.36, 588.08]`, `orientation: N` (`416.64×118.78 µm`)
- `macro_4` (`1P_256x32`): `location: [632.80, 588.08]`, `orientation: N` (`416.64×118.78 µm`)
- `macro_5` (`1P_256x32`): `location: [1262.24, 588.08]`, `orientation: N` (`416.64×118.78 µm`)

### `6L_256x32_F4`
- `macro_0` (`1P_256x32`): `location: [3.36, 3.78]`, `orientation: FS` (`416.64×118.78 µm`)
- `macro_1` (`1P_256x32`): `location: [632.80, 3.78]`, `orientation: FS` (`416.64×118.78 µm`)
- `macro_2` (`1P_256x32`): `location: [1262.24, 3.78]`, `orientation: FS` (`416.64×118.78 µm`)
- `macro_3` (`1P_256x32`): `location: [3.36, 588.08]`, `orientation: N` (`416.64×118.78 µm`)
- `macro_4` (`1P_256x32`): `location: [632.80, 588.08]`, `orientation: N` (`416.64×118.78 µm`)
- `macro_5` (`1P_256x32`): `location: [1262.24, 588.08]`, `orientation: N` (`416.64×118.78 µm`)

### `6L_512x32_F8`
- `macro_0` (`1P_512x32`): `location: [3.36, 3.78]`, `orientation: FS` (`416.64×191.34 µm`)
- `macro_1` (`1P_512x32`): `location: [632.80, 3.78]`, `orientation: FS` (`416.64×191.34 µm`)
- `macro_2` (`1P_512x32`): `location: [1262.24, 3.78]`, `orientation: FS` (`416.64×191.34 µm`)
- `macro_3` (`1P_512x32`): `location: [3.36, 515.52]`, `orientation: N` (`416.64×191.34 µm`)
- `macro_4` (`1P_512x32`): `location: [632.80, 515.52]`, `orientation: N` (`416.64×191.34 µm`)
- `macro_5` (`1P_512x32`): `location: [1262.24, 515.52]`, `orientation: N` (`416.64×191.34 µm`)

### `6L_512x32_F4`
- `macro_0` (`1P_512x32`): `location: [3.36, 3.78]`, `orientation: FS` (`416.64×191.34 µm`)
- `macro_1` (`1P_512x32`): `location: [632.80, 3.78]`, `orientation: FS` (`416.64×191.34 µm`)
- `macro_2` (`1P_512x32`): `location: [1262.24, 3.78]`, `orientation: FS` (`416.64×191.34 µm`)
- `macro_3` (`1P_512x32`): `location: [3.36, 515.52]`, `orientation: N` (`416.64×191.34 µm`)
- `macro_4` (`1P_512x32`): `location: [632.80, 515.52]`, `orientation: N` (`416.64×191.34 µm`)
- `macro_5` (`1P_512x32`): `location: [1262.24, 515.52]`, `orientation: N` (`416.64×191.34 µm`)

### `4L_256x32_F8_2P`
- `macro_0` (`1P_256x32`): `location: [3.36, 3.78]`, `orientation: FS` (`416.64×118.78 µm`)
- `macro_1` (`1P_256x32`): `location: [3.36, 588.08]`, `orientation: N` (`416.64×118.78 µm`)
- `macro_2` (`1P_256x32`): `location: [1262.24, 3.78]`, `orientation: FS` (`416.64×118.78 µm`)
- `macro_3` (`1P_256x32`): `location: [1262.24, 588.08]`, `orientation: N` (`416.64×118.78 µm`)
- `macro_4` (`2P_512x16`): `location: [632.80, 487.09]`, `orientation: N` (`402.61×219.77 µm`)

