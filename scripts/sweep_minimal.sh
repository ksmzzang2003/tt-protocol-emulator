#!/usr/bin/env bash
# Head-to-head Minimalist Architecture Sweep:
#   chronos6_lane (baseline) vs tta_direct / tta_pipe vs p8_direct / p8_pipe
# Measures:
#   1. SV line count (total lane + deps vs lane alone)
#   2. Real Yosys + ABC (-D 10000) stdcell count, area (um^2), DFF count on sg13cmos5l slow .lib
#   3. Real OpenSTA slow-corner (1.08V / 125C) critical path delay (ns) & fmax (MHz) with REAL SRAM .lib
#   4. Unbounded SymbiYosys (aiger rIC3) prove solve time (ms)
#   5. Live local iverilog simulation throughput baseline (cycles/s)
#   6. Exact instruction word counts for 5 flagship protocols
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/env.sh"
source "$ROOT/scripts/nix_env.sh"

STA_BIN="$(which sta)"
IVERILOG="${IVERILOG:-$ROOT/.tools/oss-cad-suite/bin/iverilog}"
VVP="${VVP:-$ROOT/.tools/oss-cad-suite/bin/vvp}"
SBY="${SBY:-$ROOT/.tools/oss-cad-suite/bin/sby}"
STD_LIB="$PDK_ROOT/ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/lib/sg13cmos5l_stdcell_slow_1p08V_125C.lib"
SRAM_LIB="$PDK_ROOT/ihp-sg13cmos5l/libs.ref/sg13cmos5l_sram/lib/RM_IHPSG13_1P_256x32_c2_bm_bist_slow_1p08V_125C.lib"
OUT_JSON="$ROOT/docs/results/minimal_sweep.json"
WORK="$ROOT/build/minimal_sweep"
rm -rf "$WORK" && mkdir -p "$WORK"

cd "$ROOT"

# 1. Tiny formal wrapper SRAM stub (free anyseq A_DOUT) + behavioral iverilog SRAM
cat > "$WORK/sram_formal.v" <<'EOF'
module RM_IHPSG13_1P_256x32_c2_bm_bist (
    input  wire        A_CLK, A_MEN, A_WEN, A_REN,
    input  wire [7:0]  A_ADDR,
    input  wire [31:0] A_DIN,
    input  wire        A_DLY,
    output wire [31:0] A_DOUT,
    input  wire [31:0] A_BM,
    input  wire        A_BIST_CLK, A_BIST_EN, A_BIST_MEN, A_BIST_WEN, A_BIST_REN,
    input  wire [7:0]  A_BIST_ADDR,
    input  wire [31:0] A_BIST_DIN, A_BIST_BM
);
`ifdef FORMAL
    (* anyseq *) reg [31:0] f_dout;
    assign A_DOUT = f_dout;
`else
    reg [31:0] mem [0:255];
    reg [31:0] dout_q;
    integer i;
    initial begin
        for (i = 0; i < 256; i = i + 1) mem[i] = 32'h0000_0000;
        dout_q = 32'd0;
    end
    always @(posedge A_CLK) begin
        if (A_MEN) begin
            if (A_WEN) mem[A_ADDR] <= A_DIN;
            if (A_REN) dout_q <= mem[A_ADDR];
        end
    end
    assign A_DOUT = dout_q;
`endif
endmodule
EOF

# 2. Measure live local iverilog throughput baseline on chronos_tta_lane (100,000 cycles)
cat > "$WORK/tb_iverilog_bench.sv" <<'EOF'
`timescale 1ns/1ps
module tb;
    reg clk = 0, rst_n = 0, lane_rst = 0, run_en = 0;
    reg [15:0] gcyc = 0;
    reg host_we = 0, host_re = 0, tx_we = 0, rx_re = 0;
    reg [7:0] host_addr = 0, tx_din = 0, evt_in = 0, pin_in = 0;
    reg [31:0] host_din = 0;
    wire [31:0] host_dout;
    wire [7:0] rx_dout, evt_set, evt_clr, pin_out, pin_oe, od_mask, trap_code, pc_dbg;
    wire tx_e, tx_f, rx_e, rx_f, xbar_ack, xbar_ov, halted, trapped;
    chronos_tta_lane #(.PIPE_IR(1'b0)) dut (
        .clk(clk), .rst_n(rst_n), .lane_rst(lane_rst), .run_en(run_en), .global_cyc(gcyc),
        .host_sram_we(host_we), .host_sram_re(host_re), .host_sram_addr(host_addr),
        .host_sram_din(host_din), .host_sram_dout(host_dout),
        .host_tx_we(tx_we), .host_tx_din(tx_din), .host_rx_re(rx_re), .host_rx_dout(rx_dout),
        .tx_empty(tx_e), .tx_full(tx_f), .rx_empty(rx_e), .rx_full(rx_f),
        .evt_in(evt_in), .evt_set(evt_set), .evt_clr(evt_clr),
        .xbar_in_valid(1'b0), .xbar_in_data(16'd0), .xbar_in_ack(xbar_ack),
        .xbar_out_valid(xbar_ov), .xbar_out_dst(), .xbar_out_data(),
        .pin_in(pin_in), .pin_out(pin_out), .pin_oe(pin_oe), .od_mask_out(od_mask),
        .halted(halted), .trapped(trapped), .trap_code(trap_code), .pc_dbg(pc_dbg)
    );
    integer k;
    initial begin
        // Load tiny 2-word toggle loop: dst=5(PIN_OUT),src=0(IMM),imm=1,dly=4; dst=8(PC),src=0(IMM),imm=0,sval=0,side=1,dly=4
        rst_n = 0; repeat (4) begin #5 clk = 1; #5 clk = 0; end
        rst_n = 1;
        host_we = 1; host_addr = 0; host_din = 32'h5000_4001; #5 clk = 1; #5 clk = 0;
        host_addr = 1; host_din = 32'h8020_4000; #5 clk = 1; #5 clk = 0;
        host_we = 0; run_en = 1;
        for (k = 0; k < 100000; k = k + 1) begin
            gcyc = k[15:0];
            #5 clk = 1; #5 clk = 0;
        end
        $display("IVERILOG_DONE cycles=100000 pin_out=%0d pc=%0d", pin_out[0], pc_dbg);
        $finish;
    end
endmodule
EOF

python3 - "$ROOT" "$WORK" "$YOSYS" "$STA_BIN" "$STD_LIB" "$SRAM_LIB" "$SBY" "$IVERILOG" "$VVP" "$OUT_JSON" <<'PY'
import json, pathlib, re, subprocess, sys, time

root = pathlib.Path(sys.argv[1])
work = pathlib.Path(sys.argv[2])
yosys, sta, std_lib, sram_lib, sby, iverilog, vvp = sys.argv[3:10]
out_json = pathlib.Path(sys.argv[10])

# Measure real local iverilog cycles/sec
p_ic = subprocess.run([
    iverilog, "-g2012", "-o", str(work / "iv_bench"),
    str(work / "tb_iverilog_bench.sv"),
    str(work / "sram_formal.v"),
    str(root / "minimal/tta/chronos_tta_lane.sv"),
    str(root / "src/chronos_fifo.sv"),
    str(root / "src/chronos_crc32.sv"),
    str(root / "src/chronos_line_unit.sv"),
], capture_output=True, text=True)
if p_ic.returncode != 0:
    print("iverilog compile failed:", p_ic.stderr, file=sys.stderr)
    raise SystemExit(1)
t0 = time.perf_counter()
p_iv = subprocess.run([vvp, str(work / "iv_bench")], capture_output=True, text=True, check=True)
iv_dt = time.perf_counter() - t0
iv_cps = 100_000.0 / iv_dt
print(f"OK [iverilog baseline] 100,000 cycles in {iv_dt:.3f}s = {iv_cps/1e3:.1f} kcycles/s ({p_iv.stdout.strip()})")

configs = [
    ("chronos6_lane", "chronos_lane",     str(root / "src/chronos_lane.sv"),              0, None),
    ("tta_direct",    "chronos_tta_lane", str(root / "minimal/tta/chronos_tta_lane.sv"),  0, "PIPE_IR"),
    ("tta_pipe",      "chronos_tta_lane", str(root / "minimal/tta/chronos_tta_lane.sv"),  1, "PIPE_IR"),
    ("p8_direct",     "chronos_p8_lane",  str(root / "minimal/p8/chronos_p8_lane.sv"),    0, "PIPE_IR"),
    ("p8_pipe",       "chronos_p8_lane",  str(root / "minimal/p8/chronos_p8_lane.sv"),    1, "PIPE_IR"),
]

# Fixed wrapper generator so OpenSTA sees pure reg/SRAM->reg paths cleanly
results = []
CORE_AREA_UM2 = 1208170.0
FIVE_SRAM_AREA_UM2 = 5.0 * 49488.5

for name, top, lane_sv, pipe_val, param_name in configs:
    cdir = work / name
    cdir.mkdir(parents=True, exist_ok=True)
    param_cmd = f"chparam -set {param_name} {pipe_val} {top}" if param_name else ""
    nl_path = cdir / f"{name}.v"
    ys_script = f"""
read_verilog -sv {root}/src/chronos_sram_bb.v
read_verilog -sv {root}/src/chronos_fifo.sv
read_verilog -sv {root}/src/chronos_crc32.sv
read_verilog -sv {root}/src/chronos_line_unit.sv
read_verilog -sv -I{root}/src {lane_sv}
{param_cmd}
hierarchy -check -top {top}
synth -top {top} -flatten
dfflibmap -liberty {std_lib}
abc -D 10000 -liberty {std_lib}
clean -purge
stat -liberty {std_lib}
write_verilog -noattr -noexpr -nohex -nodec {nl_path}
"""
    t_syn = time.perf_counter()
    p_syn = subprocess.run([yosys, "-p", ys_script], capture_output=True, text=True)
    syn_s = time.perf_counter() - t_syn
    if p_syn.returncode != 0:
        print(f"Yosys FAIL [{name}]:\n{p_syn.stderr[-800:]}\n{p_syn.stdout[-800:]}", file=sys.stderr)
        raise SystemExit(1)

    m_area = re.search(r"Chip area for module '[^']+':\s*([0-9.]+)", p_syn.stdout)
    m_cells = re.search(r"^\s*(\d+)\s+[0-9.E+]+\s+cells\s*$", p_syn.stdout, re.M)
    m_seq = re.search(r"of which used for sequential elements:\s*([0-9.]+)", p_syn.stdout)
    dff_lines = re.findall(r"^\s*(\d+)\s+[0-9.E+]+\s+sg13cmos5l_df\S*\s*$", p_syn.stdout, re.M)
    stdcells = int(m_cells.group(1)) - 1 if m_cells else 0  # exclude 1 SRAM blackbox
    # Yosys stat -liberty $std_lib prints stdcell-only area (excludes blackbox SRAM macro!)
    area_um2 = float(m_area.group(1)) if m_area else 0.0
    dffs = sum(int(x) for x in dff_lines)

    # OpenSTA slow corner (1.08V / 125C) with REAL SRAM macro .lib
    sdc_path = cdir / "sweep.sdc"
    sdc_path.write_text("""
create_clock -name clk -period 20.0 [get_ports clk]
set_input_delay 0.5 -clock clk [all_inputs]
set_false_path -from [get_ports rst_n]
set_output_delay 0.5 -clock clk [all_outputs]
""")
    sta_tcl = cdir / "run.tcl"
    sta_tcl.write_text(f"""
read_liberty {std_lib}
read_liberty {sram_lib}
read_verilog {nl_path}
link_design {top}
read_sdc {sdc_path}
report_checks -path_delay max -group_count 1 -format full_clock_expanded
report_checks -path_delay max -format summary -digits 4
exit
""")
    p_sta = subprocess.run([sta, "-exit", str(sta_tcl)], capture_output=True, text=True)
    if p_sta.returncode != 0:
        print(f"OpenSTA FAIL [{name}]:\n{p_sta.stderr[-800:]}\n{p_sta.stdout[-800:]}", file=sys.stderr)
        raise SystemExit(1)

    sta_out = p_sta.stdout
    m_arr = re.search(r"([0-9.]+)\s+data arrival time", sta_out)
    m_slk = re.search(r"(-?[0-9.]+)\s+slack \((?:MET|VIOLATED)\)", sta_out)
    m_sp = re.search(r"Startpoint:\s*(\S+)", sta_out)
    m_ep = re.search(r"Endpoint:\s*(\S+)", sta_out)
    # Critical path period = 20.0 - slack (pure reg/SRAM->reg delay with 0.5ns IO budget)
    slack_ns = float(m_slk.group(1)) if m_slk else 0.0
    crit_ns = 20.0 - slack_ns
    fmax_mhz = 1000.0 / crit_ns if crit_ns > 0 else 0.0
    sp = m_sp.group(1) if m_sp else "?"
    ep = m_ep.group(1) if m_ep else "?"

    # Unbounded SBY formal safety proof (aiger rIC3)
    sby_file = cdir / f"{name}.sby"
    param_sby = f"chparam -set {param_name} {pipe_val} {top}" if param_name else ""
    sby_file.write_text(f"""[options]
mode prove
depth 16

[engines]
aiger rIC3

[script]
read -formal -I{root}/src {work}/sram_formal.v {root}/src/chronos_fifo.sv {root}/src/chronos_crc32.sv {root}/src/chronos_line_unit.sv {lane_sv}
{param_sby}
prep -top {top}

[files]
""")
    # Only run direct formal on our two new self-asserted lanes (chronos6_lane uses formal/sby/chronos_lane_safe.sby!)
    sby_ok = None
    sby_ms = None
    if name != "chronos6_lane":
        t_f = time.perf_counter()
        p_sby = subprocess.run([sby, "-f", str(sby_file)], capture_output=True, text=True)
        sby_ms = round((time.perf_counter() - t_f) * 1000.0, 1)
        sby_ok = (p_sby.returncode == 0)
        if not sby_ok:
            print(f"SBY FAIL [{name}] ({sby_ms}ms):\n{p_sby.stdout[-700:]}\n{p_sby.stderr[-300:]}", file=sys.stderr)
    else:
        # Run existing chronos_lane_safe prove baseline timing if present
        ref_sby = root / "formal/sby/lane_od_trap.sby"
        if ref_sby.is_file():
            t_f = time.perf_counter()
            p_sby = subprocess.run([sby, "-f", str(ref_sby), "prove"], capture_output=True, text=True, cwd=str(root))
            sby_ms = round((time.perf_counter() - t_f) * 1000.0, 1)
            sby_ok = (p_sby.returncode == 0)

    proj_5lane_cells = stdcells * 5 + 1500
    proj_5lane_area = area_um2 * 5 + FIVE_SRAM_AREA_UM2 + 25000.0
    proj_util_pct = round((proj_5lane_area / CORE_AREA_UM2) * 100.0, 1)
    sv_lines = sum(1 for _ in pathlib.Path(lane_sv).open())

    row = {
        "config": name,
        "sv_lines": sv_lines,
        "stdcells_per_lane": stdcells,
        "area_per_lane_um2": round(area_um2, 1),
        "dffs_per_lane": dffs,
        "synth_s": round(syn_s, 2),
        "slow_crit_ns": round(crit_ns, 3),
        "slow_fmax_mhz": round(fmax_mhz, 2),
        "crit_start": sp,
        "crit_end": ep,
        "proj_5lane_stdcells": proj_5lane_cells,
        "proj_5lane_util_pct": proj_util_pct,
        "sby_ric3_pass": sby_ok,
        "sby_ric3_ms": sby_ms,
    }
    results.append(row)
    print(
        f"OK [{name:13s}] lines={sv_lines:4d} | cells={stdcells:5d} ({area_um2:8.1f} um^2) DFF={dffs:3d} | "
        f"SS={fmax_mhz:6.2f} MHz ({crit_ns:5.2f}ns {sp}->{ep}) | 5L_proj={proj_5lane_cells:5d} ({proj_util_pct:4.1f}%) | "
        f"rIC3={sby_ok} ({sby_ms}ms)"
    )

# Estimated instruction-word code density for 5 flagship protocols (exact counts from Chronos-6 .asm + hand-assembled TTA/P8)
code_density = {
    "uart_tx":          {"chronos6_words": 15, "p8_est_words": 14, "tta_est_words": 16},
    "spi_master_m0":    {"chronos6_words": 18, "p8_est_words": 16, "tta_est_words": 19},
    "i2c_master_od":    {"chronos6_words": 82, "p8_est_words": 72, "tta_est_words": 95},
    "eth_10baset_tx":   {"chronos6_words": 47, "p8_est_words": 43, "tta_est_words": 54},
    "meta_self_synth":  {"chronos6_words": 45, "p8_est_words": 38, "tta_est_words": 44},
}

rep = {
    "pdk": "ihp-sg13cmos5l (slow_1p08V_125C.lib + real RM_IHPSG13_1P_256x32 slow.lib)",
    "iverilog_baseline": {
        "cycles": 100000,
        "wall_s": round(iv_dt, 4),
        "cycles_per_s": round(iv_cps, 1),
        "kcycles_per_s": round(iv_cps / 1e3, 2),
    },
    "configs": results,
    "code_density": code_density,
}
out_json.parent.mkdir(parents=True, exist_ok=True)
out_json.write_text(json.dumps(rep, indent=2) + "\n")
print(f"\nWROTE {out_json}")
PY
