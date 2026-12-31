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

mkdir -p "$ROOT/build/cache"

python3 - "$ROOT" "$FORCE" <<'PY'
import concurrent.futures
import hashlib
import os
import pathlib
import shutil
import subprocess
import sys
import time

root = pathlib.Path(sys.argv[1])
force = sys.argv[2] == "1"
sby_dir = root / "formal/sby"
cache_dir = root / "build/cache"

MODULES = [
    "smoke_lane",
    "chronos_fifo",
    "chronos_crc32",
    "chronos_line_unit",
    "chronos_xbar",
    "chronos_host_spi",
    "chronos_pin_matrix",
    "chronos_lane",
    "host_spi_protect",
    "pin_reclaim_iso",
    "xbar_arb_fair",
    "crc_widths",
    "line_rlc_seq",
    "fifo_seq_order",
    "lane_trap_hiz",
    "isa_rtl_miter",
    "chip_top_formal",
    "meta_dma_iso",
]

def count_tasks(mod: str) -> int:
    sby_file = sby_dir / f"{mod}.sby"
    in_tasks = False
    n = 0
    for raw in sby_file.read_text().splitlines():
        line = raw.strip()
        if line.startswith("[") and line.endswith("]"):
            in_tasks = (line == "[tasks]")
            continue
        if in_tasks and line and not line.startswith("#"):
            n += 1
    return max(n, 1)

def sby_digest(mod: str) -> str:
    sby_file = sby_dir / f"{mod}.sby"
    h = hashlib.sha256()
    h.update(sby_file.read_bytes())
    in_files = False
    for raw in sby_file.read_text().splitlines():
        line = raw.strip()
        if line.startswith("[") and line.endswith("]"):
            in_files = (line == "[files]")
            continue
        if in_files and line and not line.startswith("#"):
            # Resolve relative to formal/sby
            fpath = (sby_dir / line.split()[0]).resolve()
            if fpath.is_file():
                h.update(str(fpath.relative_to(root)).encode())
                h.update(fpath.read_bytes())
            else:
                h.update(f"MISSING:{line}".encode())
    return h.hexdigest()

def run_one(mod: str):
    t0 = time.perf_counter()
    digest = sby_digest(mod)
    stamp = cache_dir / f"sby_{mod}.sha256"
    if not force and stamp.is_file() and stamp.read_text().strip() == digest:
        return (mod, True, True, (time.perf_counter() - t0) * 1000.0, f"CACHED [sby {mod}] PASS")

    for suffix in ("_bmc", "_prove", "_cover"):
        d = sby_dir / f"{mod}{suffix}"
        if d.exists():
            shutil.rmtree(d)

    proc = subprocess.run(
        ["sby", "-f", f"{mod}.sby"],
        cwd=str(sby_dir),
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )
    dt_ms = (time.perf_counter() - t0) * 1000.0
    summary = [l for l in proc.stdout.splitlines() if any(k in l for k in ("DONE (", "returned PASS", "returned pass", "ERROR", "FAIL"))]
    if proc.returncode != 0:
        return (mod, False, False, dt_ms, f"FAIL [sby {mod}] exit={proc.returncode} ({dt_ms:.0f} ms)\n" + "\n".join(proc.stdout.splitlines()[-25:]))

    stamp.write_text(digest + "\n")
    msg = f"OK   [sby {mod}] {dt_ms:.0f} ms | " + " ; ".join(s.strip() for s in summary if "DONE (" in s)
    return (mod, True, False, dt_ms, msg)

t_all = time.perf_counter()
with concurrent.futures.ThreadPoolExecutor(max_workers=min(8, os.cpu_count() or 4)) as ex:
    results = list(ex.map(run_one, MODULES))

failed = False
cached_cnt = 0
for mod, ok, cached, dt_ms, msg in results:
    print(msg)
    if cached:
        cached_cnt += 1
    if not ok:
        failed = True

total_s = time.perf_counter() - t_all
if failed:
    raise SystemExit(1)
total_tasks = sum(count_tasks(m) for m in MODULES)
print(f"OK   [sby_parallel] {len(MODULES)}/{len(MODULES)} suites ({total_tasks}/{total_tasks} tasks PASS, {cached_cnt} cached) in {total_s:.2f}s")
PY