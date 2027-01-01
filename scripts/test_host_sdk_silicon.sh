#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/env.sh"

OUT="$ROOT/build/obj_host_sdk_sil"
rm -rf "$OUT"
mkdir -p "$OUT"

verilator --cc --exe --build -j 0 --Mdir "$OUT" \
  --top-module tt_um_chronos --no-timing -O3 \
  -DFUNCTIONAL -DSIM \
  -I"$ROOT/src" \
  -Wno-STMTDLY -Wno-TIMESCALEMOD -Wno-UNUSEDSIGNAL -Wno-UNDRIVEN \
  -Wno-PINCONNECTEMPTY -Wno-DECLFILENAME -Wno-UNUSEDPARAM \
  -CFLAGS "-O3 -std=c++20 -I$ROOT/host/c" \
  "$ROOT/test/sram_model/RM_IHPSG13_1P_core_behavioral_bm_bist.v" \
  "$ROOT/test/sram_model/RM_IHPSG13_1P_256x32_c2_bm_bist.v" \
  "$ROOT/src/chronos_fifo.sv" \
  "$ROOT/src/chronos_crc32.sv" \
  "$ROOT/src/chronos_line_unit.sv" \
  "$ROOT/src/chronos_tta_lane.sv" \
  "$ROOT/src/chronos_xbar.sv" \
  "$ROOT/src/chronos_host_spi.sv" \
  "$ROOT/src/chronos_pin_matrix.sv" \
  "$ROOT/src/tt_um_chronos.sv" \
  "$ROOT/host/c/test_host_sdk_silicon.cpp" \
  > "$OUT/build.log" 2>&1

"$OUT/Vtt_um_chronos"
