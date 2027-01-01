#!/usr/bin/env python3
"""Reproducibly generate formal/lean/ChronosExec/Certs.lean from build/lean_traces/sessions.txt.

Runs scripts/gen_chronos_exec_certs.lean (concatenated with ChronosExec/Model.lean) via
`lean --run` to compute per-chunk state checkpoints; the Lean 4 kernel independently checks
every generated chunk theorem with `rfl`.
"""
import os
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MODEL = ROOT / "formal/lean/ChronosExec/Model.lean"
GEN_LEAN = ROOT / "scripts/gen_chronos_exec_certs.lean"
IN_PATH = ROOT / "build/lean_traces/sessions.txt"
OUT_PATH = ROOT / "formal/lean/ChronosExec/Certs.lean"


def main():
    lean = os.environ.get(
        "LEAN",
        str(Path.home() / ".elan/toolchains/leanprover--lean4---v4.38.0-rc1/bin/lean"),
    )
    if not Path(lean).is_file():
        lean = "lean"
    with tempfile.NamedTemporaryFile("w", suffix=".lean", delete=False) as tf:
        tf.write(MODEL.read_text())
        tf.write("\n")
        tf.write(GEN_LEAN.read_text())
        tmp_path = tf.name
    try:
        subprocess.run([lean, "--run", tmp_path, str(IN_PATH), str(OUT_PATH)], check=True)
    finally:
        Path(tmp_path).unlink(missing_ok=True)


if __name__ == "__main__":
    main()
