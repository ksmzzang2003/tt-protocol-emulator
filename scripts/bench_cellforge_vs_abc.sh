#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/env.sh"

LIB="$PDK_ROOT/ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/lib/sg13cmos5l_stdcell_slow_1p08V_125C.lib"
OUT_JSON="$ROOT/docs/results/cellforge_benchmark.json"
CF_DIR="$ROOT/build/cellforge"

cd "$ROOT"
cargo run --release -q --bin chronos_cellforge

python3 - "$ROOT" "$YOSYS" "$LIB" "$CF_DIR" "$OUT_JSON" <<'PY'
import json, pathlib, re, subprocess, sys

root = pathlib.Path(sys.argv[1])
yosys = sys.argv[2]
lib = sys.argv[3]
cf_dir = pathlib.Path(sys.argv[4])
out_json = pathlib.Path(sys.argv[5])

kernels = ["od_trap_out", "od_trap_oe", "maj3", "crc_slice", "rlc_hit", "sub_borrow"]

def parse_stat(txt: str):
    m_area = re.search(r"Chip area for module '[^']+':\s*([0-9.]+)", txt)
    m_cells = re.search(r"^\s*(\d+)\s+[0-9.]+\s+cells\s*$", txt, re.M)
    if not m_cells:
        m_cells = re.search(r"Number of cells:\s*(\d+)", txt)
    cell_lines = re.findall(r"^\s*(\d+)\s+(?:[0-9.]+\s+)?(sg13cmos5l_\S+)\s*$", txt, re.M)
    cells = int(m_cells.group(1)) if m_cells else sum(int(c) for c, _ in cell_lines)
    area = float(m_area.group(1)) if m_area else 0.0
    return cells, round(area, 4)

rows = []
tot_abc_area = 0.0
tot_cf_area = 0.0
tot_abc_cells = 0
tot_cf_cells = 0

for k in kernels:
    bv = cf_dir / f"behav_{k}.v"
    cv = cf_dir / f"cf_{k}.v"
    # 1. Yosys + ABC default area/delay techmap
    ys_abc = f"""
read_verilog {bv}
synth -top behav_{k} -flatten
dfflibmap -liberty {lib}
abc -D 10000 -liberty {lib}
clean -purge
stat -liberty {lib}
"""
    p_abc = subprocess.run([yosys, "-p", ys_abc], capture_output=True, text=True, check=True)
    abc_cells, abc_area = parse_stat(p_abc.stdout)

    # 2. CellForge structural netlist area
    ys_cf = f"""
read_liberty -ignore_miss_func {lib}
read_verilog {cv}
hierarchy -check -top cf_{k}
stat -liberty {lib}
"""
    p_cf = subprocess.run([yosys, "-p", ys_cf], capture_output=True, text=True, check=True)
    cf_cells, cf_area = parse_stat(p_cf.stdout)

    # 3. Independent Yosys SAT equivalence double-check (behav_* <-> cf_*)
    ys_eq = f"""
read_verilog {bv}
prep -top behav_{k}
rename behav_{k} gold
design -stash gold
read_liberty -ignore_miss_func {lib}
read_verilog {cv}
prep -top cf_{k}
flatten
rename cf_{k} gate
design -stash gate
design -copy-from gold -as gold gold
design -copy-from gate -as gate gate
equiv_make gold gate equiv
prep -top equiv
equiv_simple
equiv_status -assert
"""
    p_eq = subprocess.run([yosys, "-p", ys_eq], capture_output=True, text=True)
    eq_ok = (p_eq.returncode == 0)
    if not eq_ok:
        print(f"SAT FAIL [{k}]:\n{p_eq.stdout[-800:]}\n{p_eq.stderr[-400:]}", file=sys.stderr)

    delta_pct = round(((cf_area - abc_area) / abc_area) * 100.0, 2) if abc_area > 0 else 0.0
    rows.append({
        "kernel": k,
        "abc_cells": abc_cells,
        "abc_area_um2": abc_area,
        "cellforge_cells": cf_cells,
        "cellforge_area_um2": cf_area,
        "area_delta_pct": delta_pct,
        "sat_equiv_pass": eq_ok,
    })
    tot_abc_area += abc_area
    tot_cf_area += cf_area
    tot_abc_cells += abc_cells
    tot_cf_cells += cf_cells
    print(f"  [{k:12s}] ABC={abc_cells} cells ({abc_area:6.2f} um^2) | CellForge={cf_cells} cells ({cf_area:6.2f} um^2) | delta={delta_pct:+6.1f}% | SAT={'PASS' if eq_ok else 'FAIL'}")

# Macro-level benchmark: unfactored Chronos-5.2 CRC32 vs Lean-4-proven factored single-XOR Chronos-6 CRC32
crc_ref = cf_dir / "crc32_unfactored_ref.sv"
crc_new = root / "src/chronos_crc32.sv"

ys_crc_old = f"""
read_verilog -sv {crc_ref}
synth -top chronos_crc32_unfactored -flatten
dfflibmap -liberty {lib}
abc -D 10000 -liberty {lib}
clean -purge
stat -liberty {lib}
"""
p_old = subprocess.run([yosys, "-p", ys_crc_old], capture_output=True, text=True, check=True)
old_cells, old_area = parse_stat(p_old.stdout)

ys_crc_new = f"""
read_verilog -sv {crc_new}
synth -top chronos_crc32 -flatten
dfflibmap -liberty {lib}
abc -D 10000 -liberty {lib}
clean -purge
stat -liberty {lib}
"""
p_new = subprocess.run([yosys, "-p", ys_crc_new], capture_output=True, text=True, check=True)
new_cells, new_area = parse_stat(p_new.stdout)

ys_crc_eq = f"""
read_verilog -sv {crc_ref}
prep -top chronos_crc32_unfactored
rename chronos_crc32_unfactored gold
design -stash gold
read_verilog -sv {crc_new}
prep -top chronos_crc32
rename chronos_crc32 gate
design -stash gate
design -copy-from gold -as gold gold
design -copy-from gate -as gate gate
equiv_make gold gate equiv
prep -top equiv
equiv_simple
equiv_status -assert
"""
p_ceq = subprocess.run([yosys, "-p", ys_crc_eq], capture_output=True, text=True)
crc_eq_ok = (p_ceq.returncode == 0)
if not crc_eq_ok:
    print(f"SAT FAIL [macro_crc32_factored]:\n{p_ceq.stdout[-800:]}\n{p_ceq.stderr[-400:]}", file=sys.stderr)

cell_delta_pct = round(((new_cells - old_cells) / old_cells) * 100.0, 2) if old_cells else 0.0
area_delta_pct = round(((new_area - old_area) / old_area) * 100.0, 2) if old_area else 0.0
print(f"  [macro_crc32 ] UNFACT={old_cells} cells ({old_area:7.2f} um^2) | FACTORED={new_cells} cells ({new_area:7.2f} um^2) | cells={cell_delta_pct:+6.2f}% area={area_delta_pct:+6.2f}% | SAT={'PASS' if crc_eq_ok else 'FAIL'}")

tot_delta_pct = round(((tot_cf_area - tot_abc_area) / tot_abc_area) * 100.0, 2) if tot_abc_area > 0 else 0.0
rep = {
    "pdk": "ihp-sg13cmos5l (slow_1p08V_125C.lib)",
    "kernels": rows,
    "totals": {
        "abc_cells": tot_abc_cells,
        "abc_area_um2": round(tot_abc_area, 4),
        "cellforge_cells": tot_cf_cells,
        "cellforge_area_um2": round(tot_cf_area, 4),
        "area_delta_pct": tot_delta_pct,
        "all_sat_equiv_pass": all(r["sat_equiv_pass"] for r in rows),
    },
    "macro_crc32_factored": {
        "unfactored_cells": old_cells,
        "unfactored_area_um2": old_area,
        "factored_cells": new_cells,
        "factored_area_um2": new_area,
        "cell_delta": new_cells - old_cells,
        "cell_delta_pct": cell_delta_pct,
        "area_delta_um2": round(new_area - old_area, 4),
        "area_delta_pct": area_delta_pct,
        "chip_4lane_cell_delta": (new_cells - old_cells) * 4,
        "chip_4lane_area_delta_um2": round((new_area - old_area) * 4, 4),
        "sat_equiv_pass": crc_eq_ok,
    },
}
out_json.parent.mkdir(parents=True, exist_ok=True)
out_json.write_text(json.dumps(rep, indent=2) + "\n")
print(f"OK [cellforge_vs_abc] TOTAL ABC={tot_abc_cells} ({tot_abc_area:.2f} um^2) vs CellForge={tot_cf_cells} ({tot_cf_area:.2f} um^2) delta={tot_delta_pct:+.1f}% | macro_crc32 SAT={'PASS' if crc_eq_ok else 'FAIL'} -> {out_json}")
if not rep["totals"]["all_sat_equiv_pass"] or not crc_eq_ok:
    raise SystemExit(1)
PY
