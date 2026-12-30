#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/env.sh"

LIB_SLOW="$PDK_ROOT/ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/lib/sg13cmos5l_stdcell_slow_1p08V_125C.lib"
OUT_GL="$ROOT/build/tt_um_chronos_gl.v"
OUT_LOG="$ROOT/build/tt_um_chronos_ppa.log"
TARGET_PS="${1:-5000}"
MODE="${2:-speed}"

# 8x4 die = 1724.16 * 710.64 = 1,225,257.13 um^2
# 5x RM_IHPSG13_1P_256x32 (416.64 x 118.78) = 247,442.4 um^2; with 10um halo = 307,650 um^2
DIE_AREA="1225257.13"
MACRO_AREA="247442.37"
MACRO_HALO_AREA="307650.00"
SRAM_CLKQ_NS="5.44"

mkdir -p "$ROOT/build"

python3 - "$YOSYS" "$ROOT" "$LIB_SLOW" "$TARGET_PS" "$MODE" "$OUT_GL" "$OUT_LOG" "$DIE_AREA" "$MACRO_AREA" "$MACRO_HALO_AREA" "$SRAM_CLKQ_NS" <<'PY'
import re, subprocess, sys, time

yosys, root, lib_slow, target_ps, mode, out_gl, out_log, die_a, mac_a, halo_a, clkq_s = sys.argv[1:]
die_a, mac_a, halo_a, clkq_s = map(float, (die_a, mac_a, halo_a, clkq_s))

if mode == "area":
    abc_script = f"+strash;ifraig;scorr;dc2;dretime;strash;&get,-n;&dch,-f;&nf,-D,{target_ps};&put;buffer,-N,16;topo;upsize;dnsize;stime,-p"
elif mode == "speed":
    abc_script = f"+strash;scorr;ifraig;strash;dch,-f;map,-D,{target_ps};buffer;topo;upsize;dnsize;stime,-p"
else:
    raise SystemExit(f"ERROR: unknown mode '{mode}' (expected 'speed' or 'area')")

ys = f"""
read_verilog -sv -DSYNTHESIS -I{root}/src {root}/src/chronos_sram_bb.v {root}/src/chronos_fifo.sv {root}/src/chronos_crc32.sv {root}/src/chronos_line_unit.sv {root}/src/chronos_lane.sv {root}/src/chronos_xbar.sv {root}/src/chronos_host_spi.sv {root}/src/chronos_pin_matrix.sv {root}/src/tt_um_chronos.sv
hierarchy -check -top tt_um_chronos
synth -top tt_um_chronos -flatten
dfflibmap -liberty {lib_slow}
abc -D {target_ps} -liberty {lib_slow} -script {abc_script}
clean -purge
write_verilog -noattr -noexpr -nodec {out_gl}
stat -liberty {lib_slow}
"""

t0 = time.perf_counter()
proc = subprocess.run([yosys, "-p", ys], capture_output=True, text=True)
dt = time.perf_counter() - t0
with open(out_log, "w") as f:
    f.write(proc.stdout + "\n" + proc.stderr)
if proc.returncode != 0:
    print(f"FAIL [ppa_chip] exit={proc.returncode} ({dt:.1f}s)", file=sys.stderr)
    print(proc.stderr[-2500:], file=sys.stderr)
    sys.exit(proc.returncode)

txt = proc.stdout + "\n" + proc.stderr
rows = re.findall(r"^\s*(\d+)\s+(?:[0-9.E+-]+|-)\s+(sg13cmos5l_\S+)", txt, re.M)
cells = sum(int(c) for c, _ in rows)
ffs = sum(int(c) for c, nm in rows if re.match(r"sg13cmos5l_(?:df|dfr|dfs|dfsr)", nm))
am = re.search(r"Chip area for (?:top )?module '[^']*tt_um_chronos':\s+([0-9.]+)", txt)
std_area = float(am.group(1)) if am else -1.0
dm = re.search(r"Delay\s*=\s*([0-9.]+)\s*ps", txt)
delay_ps = float(dm.group(1)) if dm else -1.0
eff_util = std_area / (die_a - halo_a) * 100.0
tot_pct = (std_area + mac_a) / die_a * 100.0
# Direct-SRAM worst-case path: SRAM clk->Q (5.44 ns) + abc_delay + setup(0.35) + wire(1.50)
crit_ns = clkq_s + (delay_ps / 1000.0) + 0.35 + 1.50
fmax_mhz = 1000.0 / crit_ns if crit_ns > 0 else 0.0

print(f"OK   [ppa_chip tt_um_chronos mode={mode}] {dt:.2f}s | target={float(target_ps)/1000:.1f}ns ({1e6/float(target_ps):.1f} MHz)")
print(f"     cells={cells:,} | FFs={ffs:,} | std={std_area:,.0f} um^2 | sram={mac_a:,.0f} um^2")
print(f"     eff_util={eff_util:.1f}% (of non-halo 8x4) | total_die={tot_pct:.1f}%")
print(f"     abc_delay={delay_ps:.0f} ps | direct-SRAM crit={crit_ns:.2f} ns | est_slow_fmax={fmax_mhz:.1f} MHz")
PY
