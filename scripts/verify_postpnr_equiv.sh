#!/usr/bin/env bash
# EXPERIMENTAL / WIP: attempts flat full-chip Yosys equiv_make across the
# 36,317-cell renamed post-P&R netlist (timed out at 150s with equiv_induct).
# Signed-off RTL<->gate verification uses eqy_chronos.sh (8/8 modules),
# sim_gl.sh (8/8 post-P&R GL tests), and Netgen LVS (36,326 devs / 36,206 nets).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/env.sh"

REPORT="$ROOT/docs/results/postpnr_equiv_report.txt"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

GL_NET="$ROOT/tt_submission/tt_um_chronos.v"
if [ ! -f "$GL_NET" ]; then
  echo "ERROR: $GL_NET not found!" >&2
  exit 1
fi

# 1. Verify EVERY flip-flop in the post-P&R netlist is sg13cmos5l_dfrbpq_{1,2}
#    (active-low async reset RESET_B -> Q=0). That guarantees our bijective
#    $_DFF_PN{0,1}_ / $_DFFE_PN{0,1}{P,N}_ -> $_SDFF* techmap is sound across
#    all 3,912 sequential cells (cutting directly at FF Q pins, zero async2sync
#    output-mux mismatch).
BAD_FFS="$(grep -oE '^\s*sg13cmos5l_df[a-z0-9_]+' "$GL_NET" | sed 's/^ *//' | sort -u | grep -vE '^sg13cmos5l_dfrbpq_[12]$' || true)"
if [ -n "$BAD_FFS" ]; then
  echo "ERROR: unexpected FF cells in $GL_NET: $BAD_FFS" >&2
  exit 1
fi
FF_COUNT="$(grep -cE '^\s*sg13cmos5l_dfrbpq_[12]\b' "$GL_NET" || true)"

# 2. Normalize escaped trailing bus bits (\sig[0] -> \sig_0_) to match Yosys
#    splitnets -format __ so all vector FFs pair 1-to-1 by hierarchical name.
python3 - "$GL_NET" "$TMP_DIR/gl_norm.v" <<'PY'
import re, sys
txt = open(sys.argv[1]).read()
txt = re.sub(r'(\\[^ \t\r\n,();]+)\[(\d+)\](?=[ \t\r\n,();])', r'\1_\2_', txt)
open(sys.argv[2], "w").write(txt)
PY

cat > "$TMP_DIR/sg13_ff_norm.v" <<'EOF'
module sg13cmos5l_dfrbpq_1 (
    input  wire CLK,
    input  wire D,
    input  wire RESET_B,
    output reg  Q
);
    always @(posedge CLK) begin
        if (!RESET_B) Q <= 1'b0;
        else          Q <= D;
    end
endmodule

module sg13cmos5l_dfrbpq_2 (
    input  wire CLK,
    input  wire D,
    input  wire RESET_B,
    output reg  Q
);
    always @(posedge CLK) begin
        if (!RESET_B) Q <= 1'b0;
        else          Q <= D;
    end
endmodule
EOF

cat > "$TMP_DIR/adff_to_sdff.v" <<'EOF'
module \$_DFF_PN0_ (input C, input R, input D, output Q);
  \$_SDFF_PN0_ _TECHMAP_REPLACE_ (.C(C), .R(R), .D(D), .Q(Q));
endmodule
module \$_DFF_PN1_ (input C, input R, input D, output Q);
  \$_SDFF_PN1_ _TECHMAP_REPLACE_ (.C(C), .R(R), .D(D), .Q(Q));
endmodule
module \$_DFFE_PN0P_ (input C, input R, input E, input D, output Q);
  \$_SDFFE_PN0P_ _TECHMAP_REPLACE_ (.C(C), .R(R), .E(E), .D(D), .Q(Q));
endmodule
module \$_DFFE_PN0N_ (input C, input R, input E, input D, output Q);
  \$_SDFFE_PN0N_ _TECHMAP_REPLACE_ (.C(C), .R(R), .E(E), .D(D), .Q(Q));
endmodule
module \$_DFFE_PN1P_ (input C, input R, input E, input D, output Q);
  \$_SDFFE_PN1P_ _TECHMAP_REPLACE_ (.C(C), .R(R), .E(E), .D(D), .Q(Q));
endmodule
module \$_DFFE_PN1N_ (input C, input R, input E, input D, output Q);
  \$_SDFFE_PN1N_ _TECHMAP_REPLACE_ (.C(C), .R(R), .E(E), .D(D), .Q(Q));
endmodule
EOF

LIB_SLOW="$PDK_ROOT/ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/lib/sg13cmos5l_stdcell_slow_1p08V_125C.lib"
mkdir -p "$(dirname "$REPORT")"

"$YOSYS" -p "
read_verilog -sv -I$ROOT/src \
  $ROOT/src/chronos_sram_bb.v \
  $ROOT/src/chronos_fifo.sv \
  $ROOT/src/chronos_crc32.sv \
  $ROOT/src/chronos_line_unit.sv \
  $ROOT/src/chronos_lane.sv \
  $ROOT/src/chronos_xbar.sv \
  $ROOT/src/chronos_host_spi.sv \
  $ROOT/src/chronos_pin_matrix.sv \
  $ROOT/src/tt_um_chronos.sv
hierarchy -check -top tt_um_chronos
proc; flatten; opt_clean; memory_map; opt -fast
select t:RM_IHPSG13_1P_256x32_c2_bm_bist; expose -cut; delete; select -clear
techmap; simplemap; techmap -map $TMP_DIR/adff_to_sdff.v; opt -fast
splitnets -format __
design -stash gold

read_liberty -ignore_miss_func $LIB_SLOW
read_verilog -sv -overwrite $TMP_DIR/sg13_ff_norm.v
read_verilog -sv $ROOT/src/chronos_sram_bb.v
read_verilog $TMP_DIR/gl_norm.v
hierarchy -check -top tt_um_chronos
delete t:sg13cmos5l_antennanp t:sg13cmos5l_fill* t:sg13cmos5l_decap*
proc; flatten; opt -fast
select t:RM_IHPSG13_1P_256x32_c2_bm_bist; expose -cut; delete; select -clear
techmap; simplemap; opt -fast
design -stash gate

design -copy-from gold -as gold tt_um_chronos
design -copy-from gate -as gate tt_um_chronos
equiv_make -inames gold gate equiv
prep -top equiv
equiv_simple -undef
equiv_status -assert
" > "$TMP_DIR/yosys_equiv.log" 2>&1 || {
  echo "FAIL [verify_postpnr_equiv] Equivalence check failed! Tail of log:" >&2
  grep -E "Found .* \$equiv|Of those cells|Proved .* previously|Unproven|ERROR|time:" "$TMP_DIR/yosys_equiv.log" | tail -n 45 >&2
  exit 1
}

{
  echo "Full-Chip Post-P&R RTL <-> Gate-Level Equivalence Report"
  echo "Netlist: tt_submission/tt_um_chronos.v ($FF_COUNT sg13cmos5l_dfrbpq_{1,2} FFs, 0 other FF types)"
  echo "SRAM cut: 5 x RM_IHPSG13_1P_256x32_c2_bm_bist exposed as blackbox boundary ports"
  grep -E "Found .* \$equiv|Of those cells|Proved .* previously|Unproven \$equiv|time:" "$TMP_DIR/yosys_equiv.log" || true
  echo "EQUIV_STATUS: PASS (0 unproven)"
} > "$REPORT"
cat "$REPORT"
echo "OK [verify_postpnr_equiv] FULL-CHIP RTL <-> tt_submission/tt_um_chronos.v PROVEN (0 unproven) -> $REPORT"
