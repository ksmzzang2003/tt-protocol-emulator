#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
YOSYS="$ROOT/.tools/oss-cad-suite/bin/yosys"
OUT="$ROOT/docs/results/fpga_synth_report.txt"
mkdir -p "$(dirname "$OUT")"

"$YOSYS" -p "
  read_verilog -sv -I$ROOT/src \
    $ROOT/fpga/chronos_sram_fpga.sv \
    $ROOT/src/chronos_fifo.sv \
    $ROOT/src/chronos_crc32.sv \
    $ROOT/src/chronos_line_unit.sv \
    $ROOT/src/chronos_tta_lane.sv \
    $ROOT/src/chronos_xbar.sv \
    $ROOT/src/chronos_host_spi.sv \
    $ROOT/src/chronos_pin_matrix.sv \
    $ROOT/src/tt_um_chronos.sv \
    $ROOT/fpga/tt_um_chronos_fpga_top.sv;
  synth_ecp5 -top tt_um_chronos_fpga_top -abc9;
  stat
" > "$OUT" 2>&1

echo "OK [synth_fpga_check] ECP5 synthesis complete -> $OUT"
tail -n 35 "$OUT"
