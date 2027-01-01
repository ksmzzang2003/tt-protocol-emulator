#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LEAN_BIN="${LEAN_BIN:-$HOME/.elan/toolchains/leanprover--lean4---v4.38.0-rc1/bin}"
PLUPLU="${PLUPLU:-/Users/suminkim/lean_kernel_arena/baselines/pluplu/build/pluplu-clang}"
AITP="${AITP:-/Users/suminkim/lean_kernel_arena/baselines/aitp-binary/target/arena-build/aitp}"

FORCE="${FORCE_VERIFY:-0}"
MODULE="Chronos"
for arg in "$@"; do
  case "$arg" in
    --force) FORCE="1" ;;
    *) MODULE="$arg" ;;
  esac
done

MOD_SLUG="$(echo "$MODULE" | tr '.' '_' | tr '[:upper:]' '[:lower:]')"
OUT="$ROOT/build/${MOD_SLUG}.ndjson"
CACHE_DIR="$ROOT/build/cache"
STAMP="$CACHE_DIR/lean_${MOD_SLUG}.sha256"

mkdir -p "$ROOT/build" "$CACHE_DIR"

python3 - "$ROOT" "$LEAN_BIN" "$PLUPLU" "$AITP" "$MODULE" "$OUT" "$STAMP" "$FORCE" <<'PY'
import concurrent.futures
import hashlib
import os
import pathlib
import subprocess
import sys
import time

root, lean_bin, pluplu, aitp, module, out_path, stamp_path, force_str = sys.argv[1:]
force = force_str == "1"
env = os.environ.copy()
env["PATH"] = f"{lean_bin}:{env.get('PATH', '')}"

def run_timed(label, cmd, cwd=None, extra_env=None, stdout_path=None, capture=False):
    e = env.copy()
    if extra_env:
        e.update(extra_env)
    t0 = time.perf_counter()
    if stdout_path is not None:
        with open(stdout_path, "wb") as fout:
            res = subprocess.run(cmd, cwd=cwd, env=e, stdout=fout, stderr=subprocess.PIPE)
        stderr_txt = res.stderr.decode("utf-8", errors="replace")
        stdout_txt = ""
    else:
        res = subprocess.run(
            cmd,
            cwd=cwd,
            env=e,
            stdout=subprocess.PIPE if capture else None,
            stderr=subprocess.PIPE if capture else None,
            text=capture,
        )
        stdout_txt = (res.stdout or "") if capture else ""
        stderr_txt = (res.stderr or "") if capture else ""
    dt_ms = (time.perf_counter() - t0) * 1000.0
    if res.returncode != 0:
        print(f"FAIL [{label}] exit={res.returncode} ({dt_ms:.1f} ms)", file=sys.stderr)
        if stdout_txt or stderr_txt:
            print(stdout_txt + stderr_txt, file=sys.stderr)
        raise SystemExit(res.returncode)
    print(f"OK   [{label}] {dt_ms:.1f} ms")
    return stdout_txt, stderr_txt

# 1. Incremental lake build (fast when up to date)
run_timed("lake build", [f"{lean_bin}/lake", "build"], cwd=f"{root}/formal/lean")

# 2. Content-hash all .olean outputs + Audit.lean + script
h = hashlib.sha256()
olean_root = pathlib.Path(root) / "formal/lean/.lake/build/lib/lean"
oleans = sorted(olean_root.rglob("*.olean")) if olean_root.exists() else []
for p in oleans:
    h.update(str(p.relative_to(root)).encode())
    h.update(p.read_bytes())
mod_audit = pathlib.Path(root) / f"formal/lean/{module}/Audit.lean"
audit_file = mod_audit if mod_audit.is_file() else (pathlib.Path(root) / "formal/lean/Chronos/Audit.lean")
h.update(b"AUDIT:")
h.update(audit_file.read_bytes())
h.update(f"MOD:{module}".encode())
digest = h.hexdigest()

cache_hit = (
    not force
    and os.path.isfile(out_path)
    and os.path.isfile(stamp_path)
    and open(stamp_path).read().strip() == digest
)

if cache_hit:
    size_kb = os.path.getsize(out_path) / 1024.0
    print(f"CACHED [axiom audit + leanexport {module}] {out_path} ({size_kb:.1f} KiB)")
else:
    lean_stdlib = subprocess.check_output(
        [f"{lean_bin}/lean", "--print-libdir"], env=env, text=True
    ).strip()
    lean_path = f"{root}/formal/lean/.lake/build/lib/lean:{lean_stdlib}"

    def do_audit():
        out_txt, err_txt = run_timed(
            "axiom audit",
            [f"{lean_bin}/lean", str(audit_file)],
            extra_env={"LEAN_PATH": lean_path},
            capture=True,
        )
        for bad in ("sorryAx", "Lean.ofReduceBool", "Lean.trustCompiler"):
            if bad in out_txt or bad in err_txt:
                print(f"FAIL [axiom audit] forbidden axiom '{bad}' detected!\n{out_txt}", file=sys.stderr)
                raise SystemExit(1)
        print("OK   [axiom audit] zero sorryAx / zero ofReduceBool / zero trustCompiler")

    def do_export():
        run_timed(
            f"leanexport {module}",
            [f"{lean_bin}/leanexport", module],
            extra_env={"LEAN_PATH": lean_path},
            stdout_path=out_path,
        )

    with concurrent.futures.ThreadPoolExecutor(max_workers=2) as ex:
        f_audit = ex.submit(do_audit)
        f_export = ex.submit(do_export)
        f_audit.result()
        f_export.result()

    size_kb = os.path.getsize(out_path) / 1024.0
    print(f"INFO [ndjson] {out_path} ({size_kb:.1f} KiB)")
    with open(stamp_path, "w") as sf:
        sf.write(digest + "\n")

# 3. Always run independent dual proof kernels in parallel!
with concurrent.futures.ThreadPoolExecutor(max_workers=2) as ex:
    f_pp = ex.submit(run_timed, "pluplu-clang", [pluplu, "-j", "8", out_path])
    f_ai = ex.submit(run_timed, "aitp", [aitp, out_path], None, {"AITP_THREADS": "8"})
    f_pp.result()
    f_ai.result()
PY