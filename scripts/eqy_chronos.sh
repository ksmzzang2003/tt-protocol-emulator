#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/env.sh"

LIB_SLOW="$PDK_ROOT/ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/lib/sg13cmos5l_stdcell_slow_1p08V_125C.lib"
OUT="$ROOT/build/eqy_chronos"
mkdir -p "$OUT"

check_mod() {
  local mod="$1"
  local sv="$ROOT/src/${mod}.sv"
  local gl="$OUT/${mod}_gl.v"
  local eqy_file="$OUT/${mod}.eqy"

  "$YOSYS" -q -p "
    read_verilog -sv -I$ROOT/src $sv
    synth -top $mod -flatten
    dfflibmap -liberty $LIB_SLOW
    abc -D 10000 -liberty $LIB_SLOW
    clean -purge
    write_verilog -noattr -noexpr -nodec $gl
  "

  if [ "$mod" = "chronos_fifo" ]; then
    cat > "$eqy_file" <<EOF
[gold]
read_verilog -sv -I$ROOT/src $sv
prep -top $mod
memory_map

[gate]
read_liberty -ignore_miss_func $LIB_SLOW
read_verilog $gl
prep -top $mod

[collect *]
group *

[strategy sby]
use sby
depth 8
engine smtbmc bitwuzla
EOF
  elif [ "$mod" = "chronos_host_spi" ]; then
    cat > "$eqy_file" <<EOF
[gold]
read_verilog -sv -I$ROOT/src $sv
prep -top $mod
async2sync
select w:state_q
rename -hide
select -clear

[gate]
read_liberty -ignore_miss_func $LIB_SLOW
read_verilog $gl
prep -top $mod
async2sync
select w:state_q
rename -hide
select -clear

[collect *]
group *

[strategy pdr]
use sby
depth 8
engine aiger rIC3
EOF
  elif [ "$mod" = "chronos_pin_matrix" ] || [ "$mod" = "chronos_xbar" ]; then
    cat > "$eqy_file" <<EOF
[gold]
read_verilog -sv -I$ROOT/src $sv
prep -top $mod

[gate]
read_liberty -ignore_miss_func $LIB_SLOW
read_verilog $gl
prep -top $mod

[collect *]
group *

[strategy sby]
use sby
depth 8
engine smtbmc bitwuzla
EOF
  else
    cat > "$eqy_file" <<EOF
[gold]
read_verilog -sv -I$ROOT/src $sv
prep -top $mod

[gate]
read_liberty -ignore_miss_func $LIB_SLOW
read_verilog $gl
prep -top $mod

[strategy simple]
use sat
depth 12
EOF
  fi

  rm -rf "$OUT/${mod}_work"
  "$EQY" -f -d "$OUT/${mod}_work" "$eqy_file" | grep -E "Successfully proved designs|DONE \(|ERROR|FAIL"
}

for m in chronos_crc32 chronos_line_unit chronos_pin_matrix chronos_fifo chronos_xbar chronos_host_spi; do
  echo "=== EQY (RTL-to-SG13CMOS5L-Gate): $m ==="
  check_mod "$m"
done
echo "OK   [eqy_chronos] ALL 6 SUBMODULES PROVED EQUIVALENT TO SG13CMOS5L GATES!"
