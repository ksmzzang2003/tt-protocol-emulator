#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/env.sh"

GL_NETLIST="${1:-$ROOT/tt_submission/tt_um_chronos.v}"
if [ ! -f "$GL_NETLIST" ]; then
  echo "ERROR: Gate-level netlist not found: $GL_NETLIST" >&2
  exit 1
fi

STDCELL_V="$ROOT/build/sg13cmos5l_stdcell_verilator.v"
OBJ_DIR="$ROOT/build/obj_gl"

echo "=== [1/3] Generating Verilator-native sg13cmos5l stdcell functional model ==="
python3 "$ROOT/scripts/gen_verilator_stdcell.py" "$STDCELL_V"

echo "=== [2/3] Compiling post-P&R gate-level netlist with native ARM64 Verilator ==="
verilator --version
rm -rf "$OBJ_DIR"
verilator --cc --exe --build -j 0 \
  --Mdir "$OBJ_DIR" \
  --top-module tt_um_chronos \
  --no-timing \
  -O3 \
  -DFUNCTIONAL -DSIM -DGL_TEST \
  -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-UNOPTFLAT -Wno-UNUSEDSIGNAL \
  -Wno-UNDRIVEN -Wno-PINMISSING -Wno-PINCONNECTEMPTY -Wno-DECLFILENAME \
  -Wno-TIMESCALEMOD -Wno-MULTIDRIVEN -Wno-CASEINCOMPLETE -Wno-IMPLICIT -Wno-STMTDLY \
  -CFLAGS "-O3 -std=c++20" \
  "$STDCELL_V" \
  "$ROOT/test/sram_model/RM_IHPSG13_1P_core_behavioral_bm_bist.v" \
  "$ROOT/test/sram_model/RM_IHPSG13_1P_256x32_c2_bm_bist.v" \
  "$GL_NETLIST" \
  "$ROOT/tb/tb_gl.cpp"

echo "=== [3/3] Running post-P&R gate-level verification suite ==="
"$OBJ_DIR/Vtt_um_chronos"
