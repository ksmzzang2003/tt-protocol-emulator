#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/env.sh"

SV_FILE="${1:-$ROOT/src/smoke_lane.sv}"
TOP="${2:-smoke_lane}"
TARGET_PS="${3:-15000}" # 15 ns = 66.7 MHz slow corner target
DIE_AREA_UM2="1225257.13" # 8x4 tiles: 1724.16 * 710.64 um

LIB_SLOW="$PDK_ROOT/ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/lib/sg13cmos5l_stdcell_slow_1p08V_125C.lib"
OUT_GL="$ROOT/build/${TOP}_gl.v"
OUT_LOG="$ROOT/build/${TOP}_ppa.log"

mkdir -p "$ROOT/build"

python3 - "$YOSYS" "$SV_FILE" "$TOP" "$LIB_SLOW" "$TARGET_PS" "$OUT_GL" "$OUT_LOG" "$DIE_AREA_UM2" <<'PY'
import os, re, subprocess, sys, time

yosys, sv_file, top, lib_slow, target_ps, out_gl, out_log, die_area = sys.argv[1:]
die_area_f = float(die_area)

if not os.path.exists(lib_slow):
    print(f"ERROR: Missing Liberty file: {lib_slow}", file=sys.stderr)
    sys.exit(1)

ys = f"""
read_verilog -sv {sv_file}
synth -top {top} -flatten
dfflibmap -liberty {lib_slow}
abc -D {target_ps} -liberty {lib_slow} -script +strash;scorr;ifraig;retime,-D,{target_ps};strash;dch,-f;map,-D,{target_ps};topo;upsize;dnsize;stime,-p
clean -purge
opt_clean -purge
write_verilog -noattr -noexpr -nodec {out_gl}
stat -liberty {lib_slow}
"""

t0 = time.perf_counter()
proc = subprocess.run([yosys, "-p", ys], capture_output=True, text=True)
dt_s = time.perf_counter() - t0
with open(out_log, "w") as f:
    f.write(proc.stdout + "\n" + proc.stderr)

if proc.returncode != 0:
    print(f"FAIL [fast_ppa {top}] exit={proc.returncode} ({dt_s:.2f}s)", file=sys.stderr)
    print(proc.stderr[-2000:], file=sys.stderr)
    sys.exit(proc.returncode)

txt = proc.stdout + "\n" + proc.stderr
row_m = re.findall(r"^\s*(\d+)\s+(?:[0-9.E+-]+|-)\s+(sg13cmos5l_\S+)", txt, re.M)
cells = sum(int(c) for c, _ in row_m) if row_m else -1
ff_cnt = sum(int(c) for c, name in row_m if re.match(r"sg13cmos5l_(?:df|dfr|dfs|dfsr)", name))
area_m = re.search(r"Chip area for module '[^']+':\s+([0-9.]+)", txt)
delay_m = re.search(r"Delay\s*=\s*([0-9.]+)\s*ps", txt)
if not delay_m:
    delay_m = re.search(r"arrival\s*=\s*([0-9.]+)", txt)
area = float(area_m.group(1)) if area_m else -1.0
pct = (area / die_area_f * 100.0) if area >= 0 else -1.0
delay_ps = float(delay_m.group(1)) if delay_m else -1.0

print(f"OK   [fast_ppa {top}] {dt_s:.2f}s | target={float(target_ps)/1000:.2f}ns ({1e6/float(target_ps):.1f} MHz)")
print(f"     cells={cells} | FFs={ff_cnt} | area={area:.2f} um^2 ({pct:.3f}% of 8x4 die) | abc_delay={delay_ps:.0f} ps")
print(f"     netlist={out_gl} | log={out_log}")
PY
