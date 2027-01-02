#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/env.sh"

FORCE="${FORCE_VERIFY:-0}"
if [ "${1:-}" = "--force" ]; then FORCE="1"; fi

GL_NETLIST="$ROOT/tt_submission/tt_um_chronos.v"
STDCELL_V="$ROOT/build/sg13cmos5l_stdcell_verilator.v"
OBJ_DIR="$ROOT/build/obj_gl_run"
BUILD_STAMP="$OBJ_DIR/build.sha256"
BIN="$OBJ_DIR/Vtt_um_chronos_run"
RTL_BIN="$ROOT/build/tta_verilator/tta_lane_sim"

mkdir -p "$ROOT/build/cache" "$OBJ_DIR" "$ROOT/build/blind_eval"

if [ ! -f "$STDCELL_V" ]; then
  python3 "$ROOT/scripts/gen_verilator_stdcell.py" "$STDCELL_V"
fi

BUILD_DIGEST="$(shasum -a 256 \
  "$STDCELL_V" \
  "$ROOT/test/sram_model/RM_IHPSG13_1P_core_behavioral_bm_bist.v" \
  "$ROOT/test/sram_model/RM_IHPSG13_1P_256x32_c2_bm_bist.v" \
  "$GL_NETLIST" \
  "$ROOT/sim/tta/tta_gl_run.cpp" \
  "$ROOT/scripts/run_blind_agent_eval.sh" \
  | shasum -a 256 | awk '{print $1}')"

if [ "$FORCE" != "1" ] && [ -x "$BIN" ] && [ -f "$BUILD_STAMP" ] && [ "$(cat "$BUILD_STAMP")" = "$BUILD_DIGEST" ]; then
  echo "CACHED reusing $BIN"
else
  echo "=== Compiling generic post-PnR gate-level runner (ARM64 Verilator) ==="
  rm -rf "$OBJ_DIR"
  mkdir -p "$OBJ_DIR"
  verilator \
    --cc --exe --build -j 0 \
    --Mdir "$OBJ_DIR" \
    --top-module tt_um_chronos \
    -o Vtt_um_chronos_run \
    --no-timing -O3 \
    -DFUNCTIONAL -DSIM -DGL_TEST \
    -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-UNOPTFLAT -Wno-UNUSEDSIGNAL \
    -Wno-UNDRIVEN -Wno-PINMISSING -Wno-PINCONNECTEMPTY -Wno-DECLFILENAME \
    -Wno-TIMESCALEMOD -Wno-MULTIDRIVEN -Wno-CASEINCOMPLETE -Wno-IMPLICIT -Wno-STMTDLY \
    -CFLAGS "-O3 -std=c++20" \
    "$STDCELL_V" \
    "$ROOT/test/sram_model/RM_IHPSG13_1P_core_behavioral_bm_bist.v" \
    "$ROOT/test/sram_model/RM_IHPSG13_1P_256x32_c2_bm_bist.v" \
    "$GL_NETLIST" \
    "$ROOT/sim/tta/tta_gl_run.cpp"
  echo "$BUILD_DIGEST" > "$BUILD_STAMP"
fi

cargo build --release -q -p chronos_tta --bin blind_agent_eval
"$ROOT/target/release/blind_agent_eval" "$RTL_BIN" "$BIN"
