#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/env.sh"

FORCE="${FORCE_VERIFY:-0}"
POS_ARGS=()
for arg in "$@"; do
  case "$arg" in
    --force) FORCE="1" ;;
    *) POS_ARGS+=("$arg") ;;
  esac
done

GL_NETLIST="${POS_ARGS[0]:-$ROOT/tt_submission/tt_um_chronos.v}"
if [ ! -f "$GL_NETLIST" ]; then
  echo "ERROR: Gate-level netlist not found: $GL_NETLIST" >&2
  exit 1
fi

EXTRA_SOURCES=()
if [ -n "${GL_EXTRA_SOURCES:-}" ]; then
  read -r -a EXTRA_SOURCES <<< "$GL_EXTRA_SOURCES"
fi
if [ "${#POS_ARGS[@]}" -gt 1 ]; then
  EXTRA_SOURCES+=("${POS_ARGS[@]:1}")
fi

STDCELL_SRC="$ROOT/.tools/IHP-Open-PDK/ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/verilog/sg13cmos5l_stdcell.v"
STDCELL_V="$ROOT/build/sg13cmos5l_stdcell_verilator.v"
STDCELL_STAMP="$ROOT/build/cache/sg13cmos5l_stdcell_verilator.sha256"
OBJ_DIR="${GL_OBJ_DIR:-$ROOT/build/obj_gl}"
BUILD_STAMP="$OBJ_DIR/build.sha256"
BIN="$OBJ_DIR/Vtt_um_chronos"

mkdir -p "$ROOT/build/cache" "$OBJ_DIR"

# 1. Cache Verilator-native stdcell functional model generation
STD_DIGEST="$( (shasum -a 256 "$ROOT/scripts/gen_verilator_stdcell.py"; stat -f '%N:%z:%m' "$STDCELL_SRC" 2>/dev/null || stat -c '%n:%s:%Y' "$STDCELL_SRC") | shasum -a 256 | awk '{print $1}' )"
if [ "$FORCE" != "1" ] && [ -f "$STDCELL_V" ] && [ -f "$STDCELL_STAMP" ] && [ "$(cat "$STDCELL_STAMP")" = "$STD_DIGEST" ]; then
  echo "CACHED [1/3] reusing $STDCELL_V"
else
  echo "=== [1/3] Generating Verilator-native sg13cmos5l stdcell functional model ==="
  python3 "$ROOT/scripts/gen_verilator_stdcell.py" "$STDCELL_V"
  echo "$STD_DIGEST" > "$STDCELL_STAMP"
fi

# 2. Cache Verilator C++ compilation keyed by netlist + extras + stdcell + SRAM + tb_gl.cpp
HASH_INPUTS=(
  "$STDCELL_V"
  "$ROOT/test/sram_model/RM_IHPSG13_1P_core_behavioral_bm_bist.v"
  "$ROOT/test/sram_model/RM_IHPSG13_1P_256x32_c2_bm_bist.v"
  "$GL_NETLIST"
  "$ROOT/sim/tta/tta_gl_suite.cpp"
  "$ROOT/scripts/sim_gl.sh"
)
if [ "${#EXTRA_SOURCES[@]}" -gt 0 ]; then
  HASH_INPUTS+=("${EXTRA_SOURCES[@]}")
fi
BUILD_DIGEST="$(shasum -a 256 "${HASH_INPUTS[@]}" | shasum -a 256 | awk '{print $1}')"

if [ "$FORCE" != "1" ] && [ -x "$BIN" ] && [ -f "$BUILD_STAMP" ] && [ "$(cat "$BUILD_STAMP")" = "$BUILD_DIGEST" ]; then
  echo "CACHED [2/3] reusing $BIN"
else
  echo "=== [2/3] Compiling post-P&R gate-level netlist with native ARM64 Verilator ==="
  verilator --version
  rm -rf "$OBJ_DIR"
  mkdir -p "$OBJ_DIR"
  V_ARGS=(
    --cc --exe --build -j 0
    --Mdir "$OBJ_DIR"
    --top-module tt_um_chronos
    --no-timing
    -O3
    -DFUNCTIONAL -DSIM -DGL_TEST
    -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-UNOPTFLAT -Wno-UNUSEDSIGNAL
    -Wno-UNDRIVEN -Wno-PINMISSING -Wno-PINCONNECTEMPTY -Wno-DECLFILENAME
    -Wno-TIMESCALEMOD -Wno-MULTIDRIVEN -Wno-CASEINCOMPLETE -Wno-IMPLICIT -Wno-STMTDLY
    -CFLAGS "-O3 -std=c++20"
    "$STDCELL_V"
    "$ROOT/test/sram_model/RM_IHPSG13_1P_core_behavioral_bm_bist.v"
    "$ROOT/test/sram_model/RM_IHPSG13_1P_256x32_c2_bm_bist.v"
  )
  if [ "${#EXTRA_SOURCES[@]}" -gt 0 ]; then
    V_ARGS+=("${EXTRA_SOURCES[@]}")
  fi
  V_ARGS+=("$GL_NETLIST" "$ROOT/sim/tta/tta_gl_suite.cpp")
  verilator "${V_ARGS[@]}"
  echo "$BUILD_DIGEST" > "$BUILD_STAMP"
fi

echo "=== [3/3] Dumping Chronos-7 GL hexes & running 9/9 post-P&R gate-level suite ==="
cargo run --release -q -p chronos_tta --bin dump_gl_hex -- "$ROOT/build/gl_hex"
"$BIN" "$ROOT/build/gl_hex"