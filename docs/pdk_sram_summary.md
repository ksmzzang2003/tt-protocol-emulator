# IHP SG13CMOS5L (`ihp-sg13cmos5l`) PDK & SRAM Macro Summary

**Target Slot:** Tiny Tapeout `8x4` tiles = `1,724.16 × 710.64 µm` = **`1,225,257 µm²`** (`1.225 mm²`)  
**PDK Root:** `.tools/IHP-Open-PDK`  
**Standard-cell Libraries:**
- Slow (`1.08 V, 125°C`): `ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/lib/sg13cmos5l_stdcell_slow_1p08V_125C.lib`
- Typical (`1.20 V, 25°C`): `ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/lib/sg13cmos5l_stdcell_typ_1p20V_25C.lib`
- Fast (`1.32 V, -40°C`): `ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/lib/sg13cmos5l_stdcell_fast_1p32V_m40C.lib`
- Verilog simulation / EQY gate models: `ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/verilog/sg13cmos5l_stdcell.v` (+ `sg13cmos5l_udp.v`)

## Available Hard SRAM Macros (`sg13cmos5l_sram` → `sg13g2_sram`)

All listed macros fit physically inside the `8x4` tile bounds (`1,724.16 × 710.64 µm`). Slow-corner timing is parsed from `*_slow_1p08V_125C.lib` (worst-case table entry).

| Macro | Kbit | W × H (µm) | Area (µm²) | % of 8×4 Die | Slow max `clk→Q` | Slow max setup |
|---|---:|---|---:|---:|---:|---:|
| `RM_IHPSG13_1P_64x16_c2` | 1.0 | 236.80 × 64.36 | 15,240 | 1.24% | 5.30 ns | 1.27 ns |
| `RM_IHPSG13_1P_256x8_c3_bm_bist` | 2.0 | 236.80 × 74.10 | 17,547 | 1.43% | 5.27 ns | 1.27 ns |
| `RM_IHPSG13_1P_512x8_c3_bm_bist` | 4.0 | 236.80 × 110.38 | 26,138 | 2.13% | 5.27 ns | 1.27 ns |
| `RM_IHPSG13_1P_256x16_c2_bm_bist` | 4.0 | 236.80 × 118.78 | 28,127 | 2.30% | 5.30 ns | 1.27 ns |
| `RM_IHPSG13_1P_512x16_c2_bm_bist` | 8.0 | 236.80 × 191.34 | 45,309 | 3.70% | 6.56 ns | 1.27 ns |
| `RM_IHPSG13_1P_256x32_c2_bm_bist` | 8.0 | 416.64 × 118.78 | 49,488 | 4.04% | 5.44 ns | 1.27 ns |
| `RM_IHPSG13_1P_64x64_c2_bm_bist` | 4.0 | 784.48 × 64.36 | 50,489 | 4.12% | 5.46 ns | 1.27 ns |
| `RM_IHPSG13_1P_256x48_c2_bm_bist` | 12.0 | 596.48 × 118.78 | 70,850 | 5.78% | 5.57 ns | 1.27 ns |
| `RM_IHPSG13_1P_1024x16_c2_bm_bist` | 16.0 | 236.80 × 336.46 | 79,674 | 6.50% | 7.42 ns | 1.27 ns |
| `RM_IHPSG13_1P_512x32_c2_bm_bist` | 16.0 | 416.64 × 191.34 | 79,720 | 6.51% | 6.69 ns | 1.27 ns |
| `RM_IHPSG13_1P_256x64_c2_bm_bist` | 16.0 | 784.48 × 118.78 | 93,181 | 7.60% | 5.46 ns | 1.27 ns |
| `RM_IHPSG13_1P_1024x32_c2_bm_bist` | 32.0 | 416.64 × 336.46 | 140,183 | 11.44% | 7.55 ns | 1.27 ns |
| `RM_IHPSG13_1P_4096x8_c3_bm_bist` | 32.0 | 236.80 × 618.30 | 146,413 | 11.95% | 9.11 ns | 1.27 ns |
| `RM_IHPSG13_1P_512x64_c2_bm_bist` | 32.0 | 784.48 × 191.34 | 150,102 | 12.25% | 6.73 ns | 1.27 ns |
| `RM_IHPSG13_1P_4096x16_c3_bm_bist` | 64.0 | 416.64 × 618.30 | 257,609 | 21.02% | 9.19 ns | 1.27 ns |
| `RM_IHPSG13_1P_2048x32_c2_bm_bist` | 64.0 | 416.64 × 626.70 | 261,108 | 21.31% | 9.27 ns | 1.27 ns |
| `RM_IHPSG13_1P_1024x64_c2_bm_bist` | 64.0 | 784.48 × 336.46 | 263,946 | 21.54% | 7.58 ns | 1.27 ns |
| `RM_IHPSG13_1P_2048x64_c2_bm_bist` | 128.0 | 784.48 × 626.70 | 491,634 | 40.12% | 9.29 ns | 1.27 ns |
| `RM_IHPSG13_1P_8192x32_c4` | 256.0 | 1520.16 × 618.30 | 939,915 | 76.71% | 9.66 ns | 1.27 ns |
| `RM_IHPSG13_2P_256x8_c2_bm_bist` | 2.0 | 278.51 × 136.97 | 38,148 | 3.11% | 5.30 ns | 1.27 ns |
| `RM_IHPSG13_2P_512x8_c2_bm_bist` | 4.0 | 261.17 × 219.77 | 57,397 | 4.68% | 6.57 ns | 1.27 ns |
| `RM_IHPSG13_2P_256x16_c2_bm_bist` | 4.0 | 419.95 × 136.97 | 57,521 | 4.69% | 5.39 ns | 1.27 ns |
| `RM_IHPSG13_2P_512x16_c2_bm_bist` | 8.0 | 402.61 × 219.77 | 88,482 | 7.22% | 6.67 ns | 1.27 ns |
| `RM_IHPSG13_2P_256x32_c2_bm_bist` | 8.0 | 702.83 × 136.97 | 96,267 | 7.86% | 5.57 ns | 1.27 ns |
| `RM_IHPSG13_2P_512x32_c2_bm_bist` | 16.0 | 685.49 × 219.77 | 150,650 | 12.30% | 6.86 ns | 1.27 ns |
| `RM_IHPSG13_2P_1024x16_c2_bm_bist` | 16.0 | 402.61 × 385.37 | 155,154 | 12.66% | 7.51 ns | 1.27 ns |
| `RM_IHPSG13_2P_1024x32_c2_bm_bist` | 32.0 | 685.49 × 385.37 | 264,167 | 21.56% | 7.71 ns | 1.27 ns |

## Phase 1 Pareto Candidates (8×4 Tile Budget)

1. **4× `1P_512x32` (64 Kbit, 26.0% die)** — 4 wide 32-bit lanes, 512 instructions/lane, `6.69 ns` slow `clk→Q` (leaves ~8.3 ns in a 15 ns / 66.7 MHz `IF` stage).
2. **8× `1P_256x32` (64 Kbit, 32.3% die)** — 8 independent 32-bit lanes, 256 instructions/lane, `5.44 ns` slow `clk→Q`.
3. **4× `1P_512x16` (32 Kbit, 14.8% die)** — ultra-high routing headroom if 5-metal congestion appears.
4. **Hybrid + 1× `2P_256x32` or `2P_512x16`** — optional dedicated dual-port logic-analyzer/packet trace buffer.

> Note: Metal4 PDN alignment note from `ref/sram-example/config.json`:
> `FP_PDN_VPITCH = 44.96`, `FP_PDN_VWIDTH = 2.1`, `FP_PDN_VSPACING = 3.52`, `FP_PDN_VOFFSET = 6.15`, `ExtendPowerStripes` step via `librelane_plugin_sram_pdn.py`.
> Verify whether `256x32` / `512x32` share the same `11.24 µm` Metal4 column pitch in Phase 1 before committing macro geometry.
