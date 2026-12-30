#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/env.sh"

FORCE="${FORCE_VERIFY:-0}"
for arg in "$@"; do
  case "$arg" in
    --force) FORCE="1" ;;
  esac
done

OUT="$ROOT/build/eqy_chronos"
CACHE_DIR="$ROOT/build/cache"
mkdir -p "$OUT" "$CACHE_DIR"

python3 - "$ROOT" "$YOSYS" "$EQY" "$PDK_ROOT" "$FORCE" <<'PY'
import concurrent.futures
import hashlib
import os
import pathlib
import shutil
import subprocess
import sys
import time

root = pathlib.Path(sys.argv[1])
yosys = sys.argv[2]
eqy = sys.argv[3]
pdk_root = pathlib.Path(sys.argv[4])
force = sys.argv[5] == "1"

lib_slow = pdk_root / "ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/lib/sg13cmos5l_stdcell_slow_1p08V_125C.lib"
out_dir = root / "build/eqy_chronos"
cache_dir = root / "build/cache"
script_bytes = pathlib.Path(root / "scripts/eqy_chronos.sh").read_bytes()
lib_stat = f"{lib_slow}:{lib_slow.stat().st_size}:{lib_slow.stat().st_mtime_ns}".encode()

SUBMODS = [
    "chronos_crc32",
    "chronos_line_unit",
    "chronos_pin_matrix",
    "chronos_fifo",
    "chronos_xbar",
    "chronos_host_spi",
]

TARGETS = ["smoke_rtl_eqy", "smoke_gate_eqy"] + SUBMODS

def file_hash(h, p: pathlib.Path):
    if p.is_file():
        h.update(str(p.relative_to(root) if root in p.parents else p).encode())
        h.update(p.read_bytes())

def target_digest(name: str) -> str:
    h = hashlib.sha256()
    h.update(name.encode())
    h.update(lib_stat)
    h.update(script_bytes)
    if name == "smoke_rtl_eqy":
        file_hash(h, root / "src/smoke_lane.sv")
        file_hash(h, root / "formal/eqy/smoke_lane_opt.sv")
        file_hash(h, root / "formal/eqy/smoke_rtl_eqy.eqy")
    elif name == "smoke_gate_eqy":
        file_hash(h, root / "src/smoke_lane.sv")
        file_hash(h, root / "build/smoke_lane_gl.v")
        file_hash(h, root / "formal/eqy/smoke_gate_eqy.eqy")
    else:
        file_hash(h, root / f"src/{name}.sv")
        file_hash(h, root / "src/chronos_isa_defs.svh")
    return h.hexdigest()

def make_eqy_text(mod: str, sv: pathlib.Path, gl: pathlib.Path) -> str:
    if mod == "chronos_fifo":
        return f"""[gold]
read_verilog -sv -I{root}/src {sv}
prep -top {mod}
memory_map

[gate]
read_liberty -ignore_miss_func {lib_slow}
read_verilog {gl}
prep -top {mod}

[collect *]
group *

[strategy sby]
use sby
depth 8
engine smtbmc bitwuzla
"""
    if mod == "chronos_host_spi":
        return f"""[gold]
read_verilog -sv -I{root}/src {sv}
prep -top {mod}
async2sync
select w:state_q
rename -hide
select -clear

[gate]
read_liberty -ignore_miss_func {lib_slow}
read_verilog {gl}
prep -top {mod}
async2sync
select w:state_q
rename -hide
select -clear

[collect *]
group *

[strategy pdr]
use sby
depth 8
engine aiger rIC3
"""
    if mod in ("chronos_pin_matrix", "chronos_xbar"):
        return f"""[gold]
read_verilog -sv -I{root}/src {sv}
prep -top {mod}

[gate]
read_liberty -ignore_miss_func {lib_slow}
read_verilog {gl}
prep -top {mod}

[collect *]
group *

[strategy sby]
use sby
depth 8
engine smtbmc bitwuzla
"""
    return f"""[gold]
read_verilog -sv -I{root}/src {sv}
prep -top {mod}

[gate]
read_liberty -ignore_miss_func {lib_slow}
read_verilog {gl}
prep -top {mod}

[strategy simple]
use sat
depth 12
"""

def run_one(name: str):
    t0 = time.perf_counter()
    # Ensure smoke_lane_gl.v exists for smoke_gate_eqy
    if name == "smoke_gate_eqy" and not (root / "build/smoke_lane_gl.v").is_file():
        fp = subprocess.run([str(root / "scripts/fast_ppa.sh"), "src/smoke_lane.sv", "smoke_lane", "15000"],
                            cwd=str(root), stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        if fp.returncode != 0:
            return (name, False, False, 0.0, f"FAIL [eqy {name}] fast_ppa failed\n{fp.stdout}")

    digest = target_digest(name)
    stamp = cache_dir / f"eqy_{name}.sha256"
    if not force and stamp.is_file() and stamp.read_text().strip() == digest:
        return (name, True, True, (time.perf_counter() - t0) * 1000.0, f"CACHED [eqy {name}] PASS")

    if name in ("smoke_rtl_eqy", "smoke_gate_eqy"):
        eqy_dir = root / "formal/eqy"
        work = eqy_dir / name
        if work.exists():
            shutil.rmtree(work)
        proc = subprocess.run(
            [eqy, "-f", f"{name}.eqy"],
            cwd=str(eqy_dir),
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
        )
    else:
        sv = root / f"src/{name}.sv"
        gl = out_dir / f"{name}_gl.v"
        eqy_file = out_dir / f"{name}.eqy"
        work = out_dir / f"{name}_work"
        ys = f"""
read_verilog -sv -I{root}/src {sv}
synth -top {name} -flatten
dfflibmap -liberty {lib_slow}
abc -D 10000 -liberty {lib_slow}
clean -purge
write_verilog -noattr -noexpr -nodec {gl}
"""
        yp = subprocess.run([yosys, "-q", "-p", ys], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        if yp.returncode != 0:
            dt_ms = (time.perf_counter() - t0) * 1000.0
            return (name, False, False, dt_ms, f"FAIL [eqy {name}] yosys failed\n{yp.stdout[-1500:]}")
        eqy_file.write_text(make_eqy_text(name, sv, gl))
        if work.exists():
            shutil.rmtree(work)
        proc = subprocess.run(
            [eqy, "-f", "-d", str(work), str(eqy_file)],
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
        )

    dt_ms = (time.perf_counter() - t0) * 1000.0
    if proc.returncode != 0:
        return (name, False, False, dt_ms, f"FAIL [eqy {name}] exit={proc.returncode} ({dt_ms:.0f} ms)\n" + "\n".join(proc.stdout.splitlines()[-25:]))

    stamp.write_text(digest + "\n")
    done = [l.strip() for l in proc.stdout.splitlines() if "DONE (" in l]
    return (name, True, False, dt_ms, f"OK   [eqy {name}] {dt_ms:.0f} ms | " + " ; ".join(done))

t_all = time.perf_counter()
with concurrent.futures.ThreadPoolExecutor(max_workers=min(8, os.cpu_count() or 4)) as ex:
    results = list(ex.map(run_one, TARGETS))

failed = False
cached_cnt = 0
for name, ok, cached, dt_ms, msg in results:
    print(msg)
    if cached:
        cached_cnt += 1
    if not ok:
        failed = True

total_s = time.perf_counter() - t_all
if failed:
    raise SystemExit(1)
print(f"OK   [eqy_chronos] {len(TARGETS)}/{len(TARGETS)} PASS ({cached_cnt} cached) in {total_s:.2f}s")
PY