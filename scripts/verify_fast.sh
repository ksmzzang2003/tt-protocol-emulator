#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FORCE=0
RUN_GL=1
for arg in "$@"; do
  case "$arg" in
    --force) FORCE=1 ;;
    --no-gl) RUN_GL=0 ;;
  esac
done

export FORCE_VERIFY="$FORCE"

python3 - "$ROOT" "$FORCE" "$RUN_GL" <<'PY'
import concurrent.futures
import os
import pathlib
import subprocess
import sys
import time

root = pathlib.Path(sys.argv[1])
force = sys.argv[2] == "1"
run_gl = sys.argv[3] == "1"
ff = ["--force"] if force else []

def run_job(name: str, cmd: str):
    t0 = time.perf_counter()
    proc = subprocess.run(
        ["bash", "-euo", "pipefail", "-c", cmd],
        cwd=str(root),
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )
    dt = time.perf_counter() - t0
    return (name, proc.returncode, dt, proc.stdout)

t_start = time.perf_counter()
wave1_jobs = [
    ("hw-freeze", "./scripts/check_hardware_freeze.sh"),
    ("test-rust", "cargo test --workspace --exclude chronos_sim --quiet"),
    ("lint-sv", (
        "source ./env.sh && "
        "verilator --lint-only -Wall -Wno-PINCONNECTEMPTY -Wno-UNUSEDPARAM -Wno-UNUSEDSIGNAL -Wno-DECLFILENAME -Isrc "
        "src/chronos_sram_bb.v src/chronos_fifo.sv src/chronos_crc32.sv src/chronos_line_unit.sv "
        "src/chronos_tta_lane.sv src/chronos_xbar.sv src/chronos_host_spi.sv src/chronos_pin_matrix.sv "
        "src/tt_um_chronos.sv --top-module tt_um_chronos && "
        "verilator --lint-only -Wall -DSIM -DFUNCTIONAL -Wno-PINCONNECTEMPTY -Wno-UNUSEDPARAM -Wno-UNUSEDSIGNAL "
        "-Wno-DECLFILENAME -Wno-TIMESCALEMOD -Wno-UNDRIVEN -Isrc "
        "test/sram_model/RM_IHPSG13_1P_core_behavioral_bm_bist.v "
        "test/sram_model/RM_IHPSG13_1P_256x32_c2_bm_bist.v "
        "src/chronos_fifo.sv src/chronos_crc32.sv src/chronos_line_unit.sv "
        "src/chronos_tta_lane.sv src/chronos_xbar.sv src/chronos_host_spi.sv src/chronos_pin_matrix.sv "
        "src/tt_um_chronos.sv --top-module tt_um_chronos"
    )),
    ("check-lean", "./scripts/check_lean.sh ChronosMin " + " ".join(ff)),
    ("check-lean-exec", "./scripts/check_lean.sh ChronosExec " + " ".join(ff)),
    ("sby-formal", "./scripts/run_sby_parallel.sh " + " ".join(ff)),
    ("eqy-gate", "./scripts/eqy_chronos.sh " + " ".join(ff)),
    ("atlas-proof", "./scripts/run_atlas_proof.sh"),
    ("cdc-check", "python3 scripts/cdc_check.py"),
    ("host-sdk-sil", "./scripts/test_host_sdk_silicon.sh"),
    ("build-tta", "cargo build --release -q -p chronos_tta -p chronos_simd64 --bins"),
]

gl_netlist = root / "tt_submission/tt_um_chronos.v"
if run_gl and gl_netlist.is_file():
    wave1_jobs.append(("sim-gl", "./scripts/sim_gl.sh " + " ".join(ff)))
    wave1_jobs.append(("sim-phys", "./scripts/sim_phys_bench.sh " + " ".join(ff)))

all_results = []
failed = False

with concurrent.futures.ThreadPoolExecutor(max_workers=len(wave1_jobs)) as ex:
    futs = {ex.submit(run_job, name, cmd): name for name, cmd in wave1_jobs}
    build_sim_fut = next(f for f, n in futs.items() if n == "build-tta")

    # Launch Wave 2 immediately once build-tta finishes!
    wave2_futs = {}
    for fut in concurrent.futures.as_completed(list(futs.keys())):
        res = fut.result()
        all_results.append(res)
        name, rc, dt, out = res
        tag = "OK  " if rc == 0 else "FAIL"
        print(f"[{tag}] {name:16s} {dt:6.2f}s")
        if rc != 0:
            failed = True
            print(f"--- output ({name}) ---\n{out[-2500:]}\n---")
        if fut is build_sim_fut and rc == 0:
            for w2_name, w2_cmd in [
                ("tta-verify", "./target/release/tta_verify"),
                ("tta-synth-64", "./target/release/tta_synth_bench --seeds 64 --jitter-half --out docs/results/tta_synth_report.json"),
                ("simd64-2560", "./target/release/simd64_bench"),
            ]:
                wave2_futs[ex.submit(run_job, w2_name, w2_cmd)] = w2_name

    for fut in concurrent.futures.as_completed(list(wave2_futs.keys())):
        res = fut.result()
        all_results.append(res)
        name, rc, dt, out = res
        tag = "OK  " if rc == 0 else "FAIL"
        print(f"[{tag}] {name:16s} {dt:6.2f}s")
        if rc != 0:
            failed = True
            print(f"--- output ({name}) ---\n{out[-2500:]}\n---")

total_s = time.perf_counter() - t_start
cpu_sum = sum(r[2] for r in all_results)
print(f"\n=== verify_fast ({'COLD --force' if force else 'WARM cached'}): "
      f"wall={total_s:.2f}s | sum_stages={cpu_sum:.2f}s | eff_parallelism={cpu_sum/max(total_s,1e-3):.2f}x ===")
if failed:
    raise SystemExit(1)
print("=== ALL VERIFICATION GATES GREEN ===")
PY