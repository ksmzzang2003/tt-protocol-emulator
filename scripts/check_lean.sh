#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LEAN_BIN="${LEAN_BIN:-$HOME/.elan/toolchains/leanprover--lean4---v4.38.0-rc1/bin}"
PLUPLU="${PLUPLU:-/Users/suminkim/lean_kernel_arena/baselines/pluplu/build/pluplu-clang}"
AITP="${AITP:-/Users/suminkim/lean_kernel_arena/baselines/aitp-binary/target/arena-build/aitp}"
MODULE="${1:-Chronos}"
OUT="$ROOT/build/$(echo "$MODULE" | tr '.' '_' | tr '[:upper:]' '[:lower:]').ndjson"

mkdir -p "$ROOT/build"

python3 - "$ROOT" "$LEAN_BIN" "$PLUPLU" "$AITP" "$MODULE" "$OUT" <<'PY'
import os, subprocess, sys, time

root, lean_bin, pluplu, aitp, module, out_path = sys.argv[1:]
env = os.environ.copy()
env["PATH"] = f"{lean_bin}:{env.get('PATH', '')}"

def run_timed(label, cmd, cwd=None, extra_env=None, stdout=None, capture=False):
    e = env.copy()
    if extra_env:
        e.update(extra_env)
    t0 = time.perf_counter()
    res = subprocess.run(cmd, cwd=cwd, env=e, stdout=stdout if not capture else subprocess.PIPE,
                         stderr=subprocess.PIPE if capture else None, text=capture)
    dt_ms = (time.perf_counter() - t0) * 1000.0
    if res.returncode != 0:
        print(f"FAIL [{label}] exit={res.returncode} ({dt_ms:.1f} ms)", file=sys.stderr)
        if capture:
            print(res.stdout + res.stderr, file=sys.stderr)
        sys.exit(res.returncode)
    print(f"OK   [{label}] {dt_ms:.1f} ms")
    return res

run_timed("lake build", [f"{lean_bin}/lake", "build"], cwd=f"{root}/formal/lean")

lean_stdlib = subprocess.check_output(
    [f"{lean_bin}/lean", "--print-libdir"], env=env, text=True
).strip()
lean_path = f"{root}/formal/lean/.lake/build/lib/lean:{lean_stdlib}"

# Zero-sorry / zero-ofReduceBool axiom gate
audit_res = run_timed(
    "axiom audit",
    [f"{lean_bin}/lean", f"{root}/formal/lean/Chronos/Audit.lean"],
    extra_env={"LEAN_PATH": lean_path},
    capture=True,
)
for bad in ("sorryAx", "Lean.ofReduceBool", "Lean.trustCompiler"):
    if bad in audit_res.stdout or bad in audit_res.stderr:
        print(f"FAIL [axiom audit] forbidden axiom '{bad}' detected!\n{audit_res.stdout}", file=sys.stderr)
        sys.exit(1)
print("OK   [axiom audit] zero sorryAx / zero ofReduceBool / zero trustCompiler")

with open(out_path, "wb") as f:
    run_timed(
        f"leanexport {module}",
        [f"{lean_bin}/leanexport", module],
        extra_env={"LEAN_PATH": lean_path},
        stdout=f,
    )

size_kb = os.path.getsize(out_path) / 1024.0
print(f"INFO [ndjson] {out_path} ({size_kb:.1f} KiB)")

run_timed("pluplu-clang", [pluplu, "-j", "8", out_path])
run_timed("aitp", [aitp, out_path], extra_env={"AITP_THREADS": "8"})
PY
