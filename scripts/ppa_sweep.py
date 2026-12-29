#!/usr/bin/env python3
"""Real ihp-sg13cmos5l PPA Pareto sweep + Metal4-PDN floorplan geometry verifier."""
import os
import re
import subprocess
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
YOSYS = os.path.join(ROOT, ".tools/oss-cad-suite/bin/yosys")
LIB_SLOW = os.path.join(
    ROOT,
    ".tools/IHP-Open-PDK/ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/lib/sg13cmos5l_stdcell_slow_1p08V_125C.lib",
)

DIE_W = 1724.16
DIE_H = 710.64
DIE_AREA = DIE_W * DIE_H  # 1,225,257.13 um^2 (8x4 tiles)
TARGET_PS = 10000  # 10 ns = 100.0 MHz ABC sizing target (goal: >= 66.7 MHz slow corner)
MACRO_HALO = 12.0  # um routing halo per side around each SRAM macro

# Exact LEF dimensions + slow-corner clk->Q (from docs/pdk_sram_summary.md)
MACROS = {
    "1P_256x32": (416.64, 118.78, 5.44),
    "1P_512x32": (416.64, 191.34, 6.69),
    "1P_512x16": (236.80, 191.34, 6.56),
    "2P_512x16": (402.61, 219.77, 6.67),
}

# Metal4 PDN pitch from ref/sram-example/config.json
PDN_PITCH = 44.96
PDN_X0 = 3.36
PDN_Y0 = 3.78

def pdn_x(k):
    return round(PDN_X0 + k * PDN_PITCH, 2)

def y_top(key):
    return round(DIE_H - PDN_Y0 - MACROS[key][1], 2)

# Symmetric Metal4-PDN-aligned floorplans:
# - 2x3 columns: k=0 (3.36), k=14 (632.80), k=28 (1262.24) -> 212.80 um horizontal corridors, 45.28 um right margin
# - 2x2 columns: k=0 (3.36), k=28 (1262.24)
# - Bottom row y=3.78 (FS, pins UP); top row y=DIE_H-3.78-h (N, pins DOWN)
CANDIDATES = [
    {
        "name": "4L_512x32_F8",
        "n_lanes": 4, "sram_depth": 512, "fifo_depth": 8, "has_2p": 0,
        "kbits": 4 * 16,
        "sram_key": "1P_512x32",
        "placements": [
            (pdn_x(0),  PDN_Y0,             "FS", "1P_512x32"),
            (pdn_x(0),  y_top("1P_512x32"), "N",  "1P_512x32"),
            (pdn_x(28), PDN_Y0,             "FS", "1P_512x32"),
            (pdn_x(28), y_top("1P_512x32"), "N",  "1P_512x32"),
        ],
    },
    {
        "name": "4L_512x32_F4",
        "n_lanes": 4, "sram_depth": 512, "fifo_depth": 4, "has_2p": 0,
        "kbits": 4 * 16,
        "sram_key": "1P_512x32",
        "placements": [
            (pdn_x(0),  PDN_Y0,             "FS", "1P_512x32"),
            (pdn_x(0),  y_top("1P_512x32"), "N",  "1P_512x32"),
            (pdn_x(28), PDN_Y0,             "FS", "1P_512x32"),
            (pdn_x(28), y_top("1P_512x32"), "N",  "1P_512x32"),
        ],
    },
    {
        "name": "6L_256x32_F8",
        "n_lanes": 6, "sram_depth": 256, "fifo_depth": 8, "has_2p": 0,
        "kbits": 6 * 8,
        "sram_key": "1P_256x32",
        "placements": [
            (pdn_x(0),  PDN_Y0,             "FS", "1P_256x32"),
            (pdn_x(14), PDN_Y0,             "FS", "1P_256x32"),
            (pdn_x(28), PDN_Y0,             "FS", "1P_256x32"),
            (pdn_x(0),  y_top("1P_256x32"), "N",  "1P_256x32"),
            (pdn_x(14), y_top("1P_256x32"), "N",  "1P_256x32"),
            (pdn_x(28), y_top("1P_256x32"), "N",  "1P_256x32"),
        ],
    },
    {
        "name": "6L_256x32_F4",
        "n_lanes": 6, "sram_depth": 256, "fifo_depth": 4, "has_2p": 0,
        "kbits": 6 * 8,
        "sram_key": "1P_256x32",
        "placements": [
            (pdn_x(0),  PDN_Y0,             "FS", "1P_256x32"),
            (pdn_x(14), PDN_Y0,             "FS", "1P_256x32"),
            (pdn_x(28), PDN_Y0,             "FS", "1P_256x32"),
            (pdn_x(0),  y_top("1P_256x32"), "N",  "1P_256x32"),
            (pdn_x(14), y_top("1P_256x32"), "N",  "1P_256x32"),
            (pdn_x(28), y_top("1P_256x32"), "N",  "1P_256x32"),
        ],
    },
    {
        "name": "6L_512x32_F8",
        "n_lanes": 6, "sram_depth": 512, "fifo_depth": 8, "has_2p": 0,
        "kbits": 6 * 16,
        "sram_key": "1P_512x32",
        "placements": [
            (pdn_x(0),  PDN_Y0,             "FS", "1P_512x32"),
            (pdn_x(14), PDN_Y0,             "FS", "1P_512x32"),
            (pdn_x(28), PDN_Y0,             "FS", "1P_512x32"),
            (pdn_x(0),  y_top("1P_512x32"), "N",  "1P_512x32"),
            (pdn_x(14), y_top("1P_512x32"), "N",  "1P_512x32"),
            (pdn_x(28), y_top("1P_512x32"), "N",  "1P_512x32"),
        ],
    },
    {
        "name": "6L_512x32_F4",
        "n_lanes": 6, "sram_depth": 512, "fifo_depth": 4, "has_2p": 0,
        "kbits": 6 * 16,
        "sram_key": "1P_512x32",
        "placements": [
            (pdn_x(0),  PDN_Y0,             "FS", "1P_512x32"),
            (pdn_x(14), PDN_Y0,             "FS", "1P_512x32"),
            (pdn_x(28), PDN_Y0,             "FS", "1P_512x32"),
            (pdn_x(0),  y_top("1P_512x32"), "N",  "1P_512x32"),
            (pdn_x(14), y_top("1P_512x32"), "N",  "1P_512x32"),
            (pdn_x(28), y_top("1P_512x32"), "N",  "1P_512x32"),
        ],
    },
    {
        "name": "4L_256x32_F8_2P",
        "n_lanes": 4, "sram_depth": 256, "fifo_depth": 8, "has_2p": 1,
        "kbits": 4 * 8 + 8,
        "sram_key": "1P_256x32",
        "placements": [
            (pdn_x(0),  PDN_Y0,             "FS", "1P_256x32"),
            (pdn_x(0),  y_top("1P_256x32"), "N",  "1P_256x32"),
            (pdn_x(28), PDN_Y0,             "FS", "1P_256x32"),
            (pdn_x(28), y_top("1P_256x32"), "N",  "1P_256x32"),
            (pdn_x(14), y_top("2P_512x16"), "N",  "2P_512x16"),
        ],
    },
]


def check_floorplan(placements):
    boxes = []
    macro_area = 0.0
    macro_area_halo = 0.0
    errors = []
    for i, (x, y, orient, key) in enumerate(placements):
        w, h, _ = MACROS[key]
        macro_area += w * h
        macro_area_halo += (w + 2 * MACRO_HALO) * (h + 2 * MACRO_HALO)
        # Edge bounds match official Tiny Tapeout ref/sram-example/config.json (x=3.36, y=3.78)
        if x < 3.0 or y < 3.0 or x + w > DIE_W - 3.0 or y + h > DIE_H - 3.0:
            errors.append(f"macro {i} ({key}) near/outside die edge: ({x},{y})-({x+w:.1f},{y+h:.1f})")
        # Verify exact Metal4 PDN column alignment for 1P macros
        if key.startswith("1P_"):
            rem = (x - PDN_X0) % PDN_PITCH
            if rem > 0.02 and (PDN_PITCH - rem) > 0.02:
                errors.append(f"macro {i} ({key}) x={x} misaligned to PDN pitch {PDN_PITCH} (rem={rem:.3f})")
        boxes.append((x, y, x + w, y + h, key))
    for i in range(len(boxes)):
        for j in range(i + 1, len(boxes)):
            ax1, ay1, ax2, ay2, ak = boxes[i]
            bx1, by1, bx2, by2, bk = boxes[j]
            if not (ax2 + MACRO_HALO <= bx1 or bx2 + MACRO_HALO <= ax1 or ay2 + MACRO_HALO <= by1 or by2 + MACRO_HALO <= ay1):
                errors.append(f"macro overlap/halo violation: {i}({ak}) vs {j}({bk})")
    return macro_area, macro_area_halo, errors


def synth_one(c):
    inc_dir = os.path.join(ROOT, "src/gen")
    sv_bb = os.path.join(ROOT, "src/proto/chronos_sram_bb.sv")
    sv_lane = os.path.join(ROOT, "src/proto/chronos_lane_proto.sv")
    sv_top = os.path.join(ROOT, "src/proto/chronos_fabric_proto.sv")

    ys = f"""
read_verilog -sv -DSYNTHESIS -I{inc_dir} {sv_bb} {sv_lane} {sv_top}
chparam -set N_LANES {c['n_lanes']} -set SRAM_DEPTH {c['sram_depth']} -set FIFO_DEPTH {c['fifo_depth']} -set HAS_2P_TRACE {c['has_2p']} chronos_fabric_proto
hierarchy -check -top chronos_fabric_proto
synth -flatten
dfflibmap -liberty {LIB_SLOW}
abc -D {TARGET_PS} -liberty {LIB_SLOW} -script +strash;scorr;ifraig;strash;dch,-f;map,-D,{TARGET_PS};topo;upsize;dnsize;stime,-p
clean -purge
stat -liberty {LIB_SLOW}
"""
    t0 = time.perf_counter()
    proc = subprocess.run([YOSYS, "-p", ys], capture_output=True, text=True)
    dt = time.perf_counter() - t0
    if proc.returncode != 0:
        raise RuntimeError(f"yosys failed for {c['name']}:\n{proc.stderr[-2500:]}\n{proc.stdout[-1500:]}")
    txt = proc.stdout + "\n" + proc.stderr
    rows = re.findall(r"^\s*(\d+)\s+(?:[0-9.E+-]+|-)\s+(sg13cmos5l_\S+)", txt, re.M)
    cells = sum(int(cnt) for cnt, _ in rows)
    ffs = sum(int(cnt) for cnt, nm in rows if re.match(r"sg13cmos5l_(?:df|dfr|dfs|dfsr)", nm))
    am = re.search(r"Chip area for (?:top )?module '[^']*chronos_fabric_proto':\s+([0-9.]+)", txt)
    std_area = float(am.group(1)) if am else -1.0
    dm = re.search(r"Delay\s*=\s*([0-9.]+)\s*ps", txt)
    delay_ps = float(dm.group(1)) if dm else -1.0
    return cells, ffs, std_area, delay_ps, dt


def main():
    os.makedirs(os.path.join(ROOT, "docs"), exist_ok=True)
    target_mhz = 1e6 / TARGET_PS
    results = []
    print(f"Running real ihp-sg13cmos5l slow-corner (1.08V, 125C) PPA sweep across {len(CANDIDATES)} candidates (ABC target={target_mhz:.1f} MHz)...")
    for c in CANDIDATES:
        cells, ffs, std_area, delay_ps, dt = synth_one(c)
        macro_area, macro_area_halo, fp_errs = check_floorplan(c["placements"])
        free_area = max(1.0, DIE_AREA - macro_area_halo)
        eff_util = std_area / free_area * 100.0
        total_pct = (std_area + macro_area) / DIE_AREA * 100.0
        sram_clkq_ns = MACROS[c["sram_key"]][2]
        # Estimated slow-corner critical path: IF stage = SRAM clk->Q + setup(1.27) + wire(1.2);
        # EX stage = abc_delay + ff_clkq(0.55) + setup(0.35) + wire(1.5)
        if_ns = sram_clkq_ns + 1.27 + 1.20
        ex_ns = (delay_ps / 1000.0) + 0.55 + 0.35 + 1.50
        crit_ns = max(if_ns, ex_ns)
        fmax_mhz = 1000.0 / crit_ns if crit_ns > 0 else 0.0
        status = "OK" if (not fp_errs and eff_util <= 58.0 and fmax_mhz >= 66.7) else "WARN"
        if fp_errs:
            status = "FP_ERR"
        print(
            f"  [{status:6}] {c['name']:15} | {dt:4.1f}s | cells={cells:6d} | FFs={ffs:5d} | "
            f"std={std_area/1e3:6.1f}k | sram={macro_area/1e3:5.1f}k | util={eff_util:5.1f}% | "
            f"abc={delay_ps:6.0f}ps | est_fmax={fmax_mhz:5.1f}MHz"
        )
        results.append((c, cells, ffs, std_area, macro_area, eff_util, total_pct, delay_ps, if_ns, ex_ns, fmax_mhz, status, fp_errs, dt))

    report_path = os.path.join(ROOT, "docs/ppa_pareto_report.md")
    with open(report_path, "w") as f:
        f.write("# Chronos v1.0 — Real `ihp-sg13cmos5l` PPA Pareto Sweep Report\n\n")
        f.write(f"**Die Envelope:** Tiny Tapeout `8x4` tiles = `{DIE_W} × {DIE_H} µm` = **`{DIE_AREA:,.0f} µm²`** (`1.225 mm²`)  \n")
        f.write(f"**Slow-Corner Liberty:** `sg13cmos5l_stdcell_slow_1p08V_125C.lib` (ABC target `{TARGET_PS} ps` = `{target_mhz:.1f} MHz`, `upsize;dnsize`)  \n")
        f.write(f"**PDN Alignment Grid:** `FP_PDN_VPITCH = {PDN_PITCH} µm`, `x = {PDN_X0} + k × {PDN_PITCH}`, `y_bot = {PDN_Y0} µm`  \n")
        f.write(f"**Macro Halo:** `{MACRO_HALO} µm` per side · **Edge Margin:** `≥ 3.0 µm` (matching official TT `ref/sram-example/config.json`)\n\n")
        f.write("| Candidate | Lanes | SRAM (Kbit) | Cells | FFs | Stdcell (µm²) | SRAM (µm²) | Eff. Util (%) | Total Die (%) | ABC Delay (ps) | IF (ns) | EX (ns) | Est. Slow $f_{\\max}$ | Status |\n")
        f.write("|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|\n")
        for c, cells, ffs, std_area, macro_area, eff_util, total_pct, delay_ps, if_ns, ex_ns, fmax_mhz, status, fp_errs, _ in results:
            f.write(
                f"| `{c['name']}` | {c['n_lanes']} | {c['kbits']} | {cells:,} | {ffs:,} | "
                f"{std_area:,.0f} | {macro_area:,.0f} | {eff_util:.1f}% | {total_pct:.1f}% | "
                f"{delay_ps:.0f} | {if_ns:.2f} | {ex_ns:.2f} | **{fmax_mhz:.1f} MHz** | {status} |\n"
            )
        f.write("\n## Metal4-PDN-Aligned Floorplan Coordinates\n\n")
        for c, _, _, _, _, _, _, _, _, _, _, _, fp_errs, _ in results:
            f.write(f"### `{c['name']}`\n")
            if fp_errs:
                for e in fp_errs:
                    f.write(f"- **ERROR:** {e}\n")
            for idx, (x, y, orient, key) in enumerate(c["placements"]):
                w, h, _ = MACROS[key]
                f.write(f"- `macro_{idx}` (`{key}`): `location: [{x:.2f}, {y:.2f}]`, `orientation: {orient}` (`{w:.2f}×{h:.2f} µm`)\n")
            f.write("\n")
    print(f"WROTE {report_path}")


if __name__ == "__main__":
    main()
