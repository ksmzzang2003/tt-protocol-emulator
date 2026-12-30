#!/usr/bin/env bash
# Standalone OpenROAD incremental checkpoint loop (cached Nix env: ~0.05s startup).
# Reuses saved .odb/.spef checkpoints in runs/wokwi/ without re-running LibreLane.
#
# Usage:
#   ./scripts/or_iter.sh sta [sdc_file]                     # 3-corner post-RCX STA (~3s)
#   ./scripts/or_iter.sh grt [m2_adj] [m3_adj] [m4_adj] [pad] # DPL+GRT congestion (~6s)
#   ./scripts/or_iter.sh rsz [clock_period_ns]              # post-GRT repair_design+timing (~12s)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/nix_env.sh"

CMD="${1:-sta}"
shift || true
RUN_DIR="${OR_RUN_DIR:-$ROOT/runs/wokwi}"
OUT_DIR="$ROOT/build/or_iter"
mkdir -p "$OUT_DIR"

LIB_STD_FAST="$PDK_ROOT/$PDK/libs.ref/sg13cmos5l_stdcell/lib/sg13cmos5l_stdcell_fast_1p32V_m40C.lib"
LIB_STD_SLOW="$PDK_ROOT/$PDK/libs.ref/sg13cmos5l_stdcell/lib/sg13cmos5l_stdcell_slow_1p08V_125C.lib"
LIB_STD_TYP="$PDK_ROOT/$PDK/libs.ref/sg13cmos5l_stdcell/lib/sg13cmos5l_stdcell_typ_1p20V_25C.lib"
LIB_SRAM_FAST="$PDK_ROOT/$PDK/libs.ref/sg13cmos5l_sram/lib/RM_IHPSG13_1P_256x32_c2_bm_bist_fast_1p32V_m55C.lib"
LIB_SRAM_SLOW="$PDK_ROOT/$PDK/libs.ref/sg13cmos5l_sram/lib/RM_IHPSG13_1P_256x32_c2_bm_bist_slow_1p08V_125C.lib"
LIB_SRAM_TYP="$PDK_ROOT/$PDK/libs.ref/sg13cmos5l_sram/lib/RM_IHPSG13_1P_256x32_c2_bm_bist_typ_1p20V_25C.lib"

find_latest() {
  local pattern="$1"
  find "$RUN_DIR" -maxdepth 3 -path "$pattern" | sort | tail -n 1
}

read_libs_tcl() {
  cat <<EOF
define_corners nom_fast_1p32V_m40C nom_slow_1p08V_125C nom_typ_1p20V_25C
read_liberty -corner nom_fast_1p32V_m40C $LIB_STD_FAST
read_liberty -corner nom_fast_1p32V_m40C $LIB_SRAM_FAST
read_liberty -corner nom_slow_1p08V_125C $LIB_STD_SLOW
read_liberty -corner nom_slow_1p08V_125C $LIB_SRAM_SLOW
read_liberty -corner nom_typ_1p20V_25C  $LIB_STD_TYP
read_liberty -corner nom_typ_1p20V_25C  $LIB_SRAM_TYP
EOF
}

case "$CMD" in
  sta)
    ODB="$(find_latest '*/57-odb-cellfrequencytables/tt_um_chronos.odb')"
    SPEF="$(find_latest '*/58-openroad-rcx/nom/tt_um_chronos.nom.spef')"
    SDC="${1:-$(find_latest '*/final/sdc/tt_um_chronos.sdc')}"
    if [ -z "$ODB" ] || [ -z "$SPEF" ] || [ -z "$SDC" ]; then
      echo "ERROR: Missing ODB/SPEF/SDC checkpoints under $RUN_DIR" >&2
      exit 1
    fi
    TCL="$OUT_DIR/sta.tcl"
    {
      read_libs_tcl
      cat <<EOF
read_db $ODB
read_sdc $SDC
read_spef -corner nom_fast_1p32V_m40C $SPEF
read_spef -corner nom_slow_1p08V_125C $SPEF
read_spef -corner nom_typ_1p20V_25C  $SPEF
puts "=== 3-CORNER POST-RCX STA ($SDC) ==="
foreach c {nom_slow_1p08V_125C nom_typ_1p20V_25C nom_fast_1p32V_m40C} {
    puts "--- Corner: \$c ---"
    report_checks -path_delay max -corner \$c -format summary
    report_checks -path_delay min -corner \$c -format summary
}
EOF
    } > "$TCL"
    "$OPENROAD_BIN" -no_splash -exit -threads 10 "$TCL"
    ;;
  grt)
    M2_ADJ="${1:-0.35}"
    M3_ADJ="${2:-0.10}"
    M4_ADJ="${3:-0.00}"
    PAD="${4:-0}"
    ODB="$(find_latest '*/38-openroad-resizertimingpostcts/tt_um_chronos.odb')"
    if [ -z "$ODB" ]; then
      echo "ERROR: Missing post-CTS ODB checkpoint under $RUN_DIR" >&2
      exit 1
    fi
    TCL="$OUT_DIR/grt.tcl"
    cat > "$TCL" <<EOF
read_db $ODB
if {$PAD > 0} {
    set pad_side [expr {$PAD / 2}]
    set_placement_padding -global -left \$pad_side -right \$pad_side
    set_placement_padding -masters {sg13cmos5l_fill_* sg13cmos5l_decap_*} -left 0 -right 0
    detailed_placement
}
set_routing_layers -signal Metal2-Metal4 -clock Metal2-Metal4
set_global_routing_layer_adjustment Metal2 $M2_ADJ
set_global_routing_layer_adjustment Metal3 $M3_ADJ
set_global_routing_layer_adjustment Metal4 $M4_ADJ
global_route -congestion_iterations 100 -verbose
EOF
    "$OPENROAD_BIN" -no_splash -exit -threads 10 "$TCL"
    ;;
  rsz)
    CLK_P="${1:-20.0}"
    ODB="$(find_latest '*/40-openroad-globalrouting/tt_um_chronos.odb')"
    SDC="$(find_latest '*/38-openroad-resizertimingpostcts/tt_um_chronos.sdc')"
    if [ -z "$ODB" ] || [ -z "$SDC" ]; then
      echo "ERROR: Missing GRT ODB/SDC checkpoints under $RUN_DIR" >&2
      exit 1
    fi
    TCL="$OUT_DIR/rsz.tcl"
    {
      read_libs_tcl
      cat <<EOF
read_db $ODB
read_sdc $SDC
create_clock -name clk -period $CLK_P [get_ports {clk}]
set_wire_rc -signal -layer Metal3
set_wire_rc -clock -layer Metal4
estimate_parasitics -global_routing
puts "=== BEFORE POST-GRT REPAIR (period=${CLK_P}ns) ==="
foreach c {nom_slow_1p08V_125C nom_typ_1p20V_25C nom_fast_1p32V_m40C} {
    puts "--- \$c ---"
    report_checks -path_delay max -corner \$c -format summary
    report_checks -path_delay min -corner \$c -format summary
}
repair_design -slew_margin 30 -cap_margin 30 -verbose
repair_timing -setup -setup_margin 0.05 -verbose
repair_timing -hold -hold_margin 0.10 -verbose
puts "=== AFTER POST-GRT REPAIR (period=${CLK_P}ns) ==="
foreach c {nom_slow_1p08V_125C nom_typ_1p20V_25C nom_fast_1p32V_m40C} {
    puts "--- \$c ---"
    report_checks -path_delay max -corner \$c -format summary
    report_checks -path_delay min -corner \$c -format summary
}
EOF
    } > "$TCL"
    "$OPENROAD_BIN" -no_splash -exit -threads 10 "$TCL"
    ;;
  *)
    echo "Usage: $0 {sta [sdc]|grt [m2_adj] [m3_adj] [m4_adj] [pad]|rsz [period_ns]}" >&2
    exit 1
    ;;
esac