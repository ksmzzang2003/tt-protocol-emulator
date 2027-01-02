#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/nix_env.sh"

OUT_JSON="$ROOT/docs/results/silicon_pvt_physics.json"
mkdir -p "$(dirname "$OUT_JSON")" "$ROOT/build/phys_sta"

python3 - "$ROOT" "$OUT_JSON" <<'PY'
import json
import math
import pathlib
import re
import subprocess
import sys

root = pathlib.Path(sys.argv[1])
out_json = pathlib.Path(sys.argv[2])
netlist = root / "tt_submission/tt_um_chronos.v"
spef = root / "tt_submission/tt_um_chronos.nom.spef"
base_sdc = root / "runs/wokwi/58-openroad-stapostpnr/nom_slow_1p08V_125C/resolved.sdc"
std_dir = root / ".tools/IHP-Open-PDK/ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/lib"
sram_dir = root / ".tools/IHP-Open-PDK/ihp-sg13g2/libs.ref/sg13g2_sram/lib"

def run_sta(tcl: str, label: str) -> str:
    res = subprocess.run(
        ["sta", "-no_init", "-exit"],
        input=tcl,
        text=True,
        capture_output=True,
        cwd=str(root),
    )
    if res.returncode != 0:
        raise RuntimeError(f"OpenSTA failed in [{label}] (rc={res.returncode}):\n{res.stderr}\n{res.stdout[-2000:]}")
    return res.stdout

def parse_wns(txt: str, marker: str) -> float:
    m = re.search(rf"^{re.escape(marker)}\s+(-?[0-9.eE+-]+)", txt, re.M)
    if not m:
        raise RuntimeError(f"Missing marker {marker} in OpenSTA output:\n{txt[-1200:]}")
    return float(m.group(1))

def parse_power_mw(txt: str) -> dict:
    # OpenSTA report_power Total row: Total  internal  switching  leakage  total  100.0%
    m = re.search(
        r"^Total\s+([0-9.eE+-]+)\s+([0-9.eE+-]+)\s+([0-9.eE+-]+)\s+([0-9.eE+-]+)",
        txt,
        re.M,
    )
    if not m:
        return {}
    return {
        "internal_mw": round(float(m.group(1)) * 1000.0, 4),
        "switching_mw": round(float(m.group(2)) * 1000.0, 4),
        "leakage_mw": round(float(m.group(3)) * 1000.0, 5),
        "total_mw": round(float(m.group(4)) * 1000.0, 4),
    }

def base_load_tcl(cell_lib: pathlib.Path, sram_lib: pathlib.Path, period_ns: float, derate_early=0.95, derate_late=1.05) -> str:
    return f"""
read_liberty {cell_lib}
read_liberty {sram_lib}
read_verilog {netlist}
link_design tt_um_chronos
read_spef {spef}
read_sdc {base_sdc}
create_clock -name clk -period {period_ns:.6f} [get_ports {{clk}}]
set_clock_transition 0.1500 [get_clocks {{clk}}]
set_clock_uncertainty -setup 0.2500 [get_clocks {{clk}}]
set_clock_uncertainty -hold 0.0500 [get_clocks {{clk}}]
set_propagated_clock [get_clocks {{clk}}]
set_timing_derate -early {derate_early:.4f}
set_timing_derate -late {derate_late:.4f}
"""

# ------------------------------------------------------------------
# 1. 6-Corner Foundry PVT Envelope (-40C to +125C, 1.08V to 1.65V)
# ------------------------------------------------------------------
corners_spec = [
    ("slow_1p08V_125C", 1.08, 125, "sg13cmos5l_stdcell_slow_1p08V_125C.lib", "RM_IHPSG13_1P_256x32_c2_bm_bist_slow_1p08V_125C.lib", "exact_1p2v_rail"),
    ("typ_1p20V_25C",   1.20,  25, "sg13cmos5l_stdcell_typ_1p20V_25C.lib",   "RM_IHPSG13_1P_256x32_c2_bm_bist_typ_1p20V_25C.lib",   "exact_1p2v_rail"),
    ("fast_1p32V_m40C", 1.32, -40, "sg13cmos5l_stdcell_fast_1p32V_m40C.lib", "RM_IHPSG13_1P_256x32_c2_bm_bist_fast_1p32V_m55C.lib", "exact_1p2v_rail"),
    ("slow_1p35V_125C", 1.35, 125, "sg13cmos5l_stdcell_slow_1p35V_125C.lib", "RM_IHPSG13_1P_256x32_c2_bm_bist_slow_1p08V_125C.lib", "SRAM macro lib characterized at 1.08/1.20/1.32V; shows logic-path headroom"),
    ("typ_1p50V_25C",   1.50,  25, "sg13cmos5l_stdcell_typ_1p50V_25C.lib",   "RM_IHPSG13_1P_256x32_c2_bm_bist_typ_1p20V_25C.lib",   "SRAM macro lib characterized at 1.08/1.20/1.32V; shows logic-path headroom"),
    ("fast_1p65V_m40C", 1.65, -40, "sg13cmos5l_stdcell_fast_1p65V_m40C.lib", "RM_IHPSG13_1P_256x32_c2_bm_bist_fast_1p32V_m55C.lib", "SRAM macro lib characterized at 1.08/1.20/1.32V; shows logic-path headroom"),
]

pvt_results = []
print("=== [1/5] 6-Corner Foundry PVT Sweep (OpenSTA 3.1.0, Post-RCX SPEF) ===")
for name, vdd, temp_c, clib, slib, note in corners_spec:
    # Single OpenSTA run measures @13.5ns and @16.666667ns (60 MHz) + power
    tcl = base_load_tcl(std_dir / clib, sram_dir / slib, 13.5) + """
puts "WNS_MAX_13P5 [sta::worst_slack_cmd max]"
puts "WNS_MIN_13P5 [sta::worst_slack_cmd min]"
report_power
create_clock -name clk -period 16.666667 [get_ports {clk}]
set_clock_transition 0.1500 [get_clocks {clk}]
set_clock_uncertainty -setup 0.2500 [get_clocks {clk}]
set_clock_uncertainty -hold 0.0500 [get_clocks {clk}]
set_propagated_clock [get_clocks {clk}]
puts "WNS_MAX_60M [sta::worst_slack_cmd max]"
puts "WNS_MIN_60M [sta::worst_slack_cmd min]"
exit
"""
    out = run_sta(tcl, f"pvt:{name}")
    # sta::worst_slack_cmd returns seconds!
    wns_13p5_s = parse_wns(out, "WNS_MAX_13P5")
    hold_13p5_s = parse_wns(out, "WNS_MIN_13P5")
    wns_60m_s = parse_wns(out, "WNS_MAX_60M")
    hold_60m_s = parse_wns(out, "WNS_MIN_60M")
    wns_13p5 = round(wns_13p5_s * 1e9, 4)
    hold_13p5 = round(hold_13p5_s * 1e9, 4)
    wns_60m = round(wns_60m_s * 1e9, 4)
    min_period_ns = 13.5 - wns_13p5
    fmax_mhz = round(1000.0 / min_period_ns, 2) if min_period_ns > 0 else 0.0
    pwr = parse_power_mw(out)
    rec = {
        "corner": name,
        "voltage_v": vdd,
        "temp_c": temp_c,
        "fmax_mhz": fmax_mhz,
        "setup_wns_13p5ns_ns": wns_13p5,
        "setup_wns_60mhz_ns": wns_60m,
        "hold_wns_ns": hold_13p5,
        "pass_60mhz": (wns_60m >= 0.0 and hold_13p5 >= 0.0),
        "power_at_13p5ns": pwr,
        "sram_rail_note": note,
    }
    pvt_results.append(rec)
    print(f"  {name:18s} V={vdd:.2f} T={temp_c:4d}C | fmax={fmax_mhz:6.2f} MHz | WNS@60M={wns_60m:+6.3f} ns | hold={hold_13p5:+6.3f} ns | P={pwr.get('total_mw', 0):.2f} mW (leak={pwr.get('leakage_mw', 0):.4f} mW)")

# ------------------------------------------------------------------
# 2. OCV / Within-Die Thermal-Gradient Derate Sweep (0%, ±5%, ±10%, ±15%)
# ------------------------------------------------------------------
print("=== [2/5] OCV / Within-Die Thermal-Gradient Derate Sweep ===")
derate_levels = [(0, 1.00, 1.00), (5, 0.95, 1.05), (10, 0.90, 1.10), (15, 0.85, 1.15)]
ocv_results = []
tcl_slow_ocv = base_load_tcl(
    std_dir / "sg13cmos5l_stdcell_slow_1p08V_125C.lib",
    sram_dir / "RM_IHPSG13_1P_256x32_c2_bm_bist_slow_1p08V_125C.lib",
    16.666667,
)
for pct, e, l in derate_levels:
    tcl_slow_ocv += f"""
set_timing_derate -early {e:.4f}
set_timing_derate -late {l:.4f}
puts "SS_WNS_{pct} [sta::worst_slack_cmd max]"
puts "SS_HOLD_{pct} [sta::worst_slack_cmd min]"
"""
tcl_slow_ocv += "exit\n"
out_ss_ocv = run_sta(tcl_slow_ocv, "ocv_slow")

tcl_fast_ocv = base_load_tcl(
    std_dir / "sg13cmos5l_stdcell_fast_1p32V_m40C.lib",
    sram_dir / "RM_IHPSG13_1P_256x32_c2_bm_bist_fast_1p32V_m55C.lib",
    16.666667,
)
for pct, e, l in derate_levels:
    tcl_fast_ocv += f"""
set_timing_derate -early {e:.4f}
set_timing_derate -late {l:.4f}
puts "FF_HOLD_{pct} [sta::worst_slack_cmd min]"
"""
tcl_fast_ocv += "exit\n"
out_ff_ocv = run_sta(tcl_fast_ocv, "ocv_fast")

for pct, e, l in derate_levels:
    ss_wns = round(parse_wns(out_ss_ocv, f"SS_WNS_{pct}") * 1e9, 4)
    ss_hold = round(parse_wns(out_ss_ocv, f"SS_HOLD_{pct}") * 1e9, 4)
    ff_hold = round(parse_wns(out_ff_ocv, f"FF_HOLD_{pct}") * 1e9, 4)
    eff_fmax = round(1000.0 / (16.666667 - ss_wns), 2)
    rec = {
        "derate_pct": pct,
        "early_factor": e,
        "late_factor": l,
        "ss_setup_wns_60mhz_ns": ss_wns,
        "ss_hold_wns_ns": ss_hold,
        "ff_hold_wns_ns": ff_hold,
        "ss_effective_fmax_mhz": eff_fmax,
        "pass_60mhz": (ss_wns >= 0.0 and ss_hold >= 0.0 and ff_hold >= 0.0),
    }
    ocv_results.append(rec)
    print(f"  ±{pct:2d}% ({e:.2f}/{l:.2f}) | SS WNS@60M={ss_wns:+6.3f} ns | eff fmax={eff_fmax:6.2f} MHz | FF hold={ff_hold:+6.3f} ns | pass={rec['pass_60mhz']}")

# ------------------------------------------------------------------
# 3. Clock Jitter & Supply-Droop Uncertainty Sweep (SS @ 60 MHz, ±5% OCV)
# ------------------------------------------------------------------
print("=== [3/5] Clock Jitter & Supply-Droop Margin Sweep (SS @ 60 MHz) ===")
unc_values = [0.25, 0.50, 1.00, 2.00, 3.00, 3.50, 4.00]
tcl_jit = base_load_tcl(
    std_dir / "sg13cmos5l_stdcell_slow_1p08V_125C.lib",
    sram_dir / "RM_IHPSG13_1P_256x32_c2_bm_bist_slow_1p08V_125C.lib",
    16.666667,
    0.95,
    1.05,
)
for i, u in enumerate(unc_values):
    tcl_jit += f"""
set_clock_uncertainty -setup {u:.4f} [get_clocks {{clk}}]
puts "JIT_WNS_{i} [sta::worst_slack_cmd max]"
"""
tcl_jit += "exit\n"
out_jit = run_sta(tcl_jit, "jitter")
jitter_results = []
neg_ctrl_found = False
for i, u in enumerate(unc_values):
    wns = round(parse_wns(out_jit, f"JIT_WNS_{i}") * 1e9, 4)
    ok = wns >= 0.0
    if not ok:
        neg_ctrl_found = True
    jitter_results.append({"uncertainty_ns": u, "setup_wns_60mhz_ns": wns, "pass_60mhz": ok})
    print(f"  unc={u:4.2f} ns | SS WNS@60M={wns:+6.3f} ns | pass={ok}")

# ------------------------------------------------------------------
# 4. External PCB / Probe / Cable Capacitive Load Sweep (SS & TT)
# ------------------------------------------------------------------
print("=== [4/5] External PCB/Probe Capacitive Load Sweep (0.006 -> 30 pF) ===")
loads_pf = [0.006, 0.039, 0.108, 0.500, 2.000, 10.000, 30.000]

def run_load_sweep(clib_name: str, slib_name: str, tag: str) -> list:
    tcl = base_load_tcl(std_dir / clib_name, sram_dir / slib_name, 16.666667, 0.95, 1.05)
    for i, lp in enumerate(loads_pf):
        tcl += f"""
set_load {lp:.4f} [get_ports {{uo_out[*] uio_out[*]}}]
puts "LD_WNS_{i} [sta::worst_slack_cmd max]"
puts "LD_CHK_BEGIN_{i}"
report_checks -to [get_ports {{uo_out[*] uio_out[*]}}] -path_delay max -group_path_count 1 -digits 4
puts "LD_CHK_END_{i}"
set _max_rs 0.0
set _max_fs 0.0
foreach _pt [get_ports {{uo_out[*] uio_out[*]}}] {{
  set _rs [get_property $_pt slew_max_rise]
  set _fs [get_property $_pt slew_max_fall]
  if {{$_rs > $_max_rs}} {{ set _max_rs $_rs }}
  if {{$_fs > $_max_fs}} {{ set _max_fs $_fs }}
}}
puts "LD_SR_{i} $_max_rs"
puts "LD_SF_{i} $_max_fs"
"""
    tcl += "exit\n"
    out = run_sta(tcl, f"load_{tag}")
    rows = []
    for i, lp in enumerate(loads_pf):
        wns = round(parse_wns(out, f"LD_WNS_{i}") * 1e9, 4)
        blk_m = re.search(rf"LD_CHK_BEGIN_{i}(.*?)LD_CHK_END_{i}", out, re.S)
        arr_m = re.search(r"([0-9.eE+-]+)\s+data arrival time", blk_m.group(1) if blk_m else "")
        arr = round(float(arr_m.group(1)), 4) if arr_m else 0.0
        # get_property slew_max_* return time in Liberty units (ns)
        sr = round(parse_wns(out, f"LD_SR_{i}"), 4)
        sf = round(parse_wns(out, f"LD_SF_{i}"), 4)
        rows.append({
            "load_pf": lp,
            "worst_output_arrival_ns": arr,
            "worst_rise_slew_ns": sr,
            "worst_fall_slew_ns": sf,
            "setup_wns_60mhz_ns": wns,
            "pass_60mhz": wns >= 0.0,
        })
        print(f"  [{tag}] C={lp:6.3f} pF | arr={arr:6.3f} ns | slew={sr:6.3f}r/{sf:6.3f}f ns | WNS@60M={wns:+6.3f} ns")
    return rows

load_ss = run_load_sweep("sg13cmos5l_stdcell_slow_1p08V_125C.lib", "RM_IHPSG13_1P_256x32_c2_bm_bist_slow_1p08V_125C.lib", "SS")
load_tt = run_load_sweep("sg13cmos5l_stdcell_typ_1p20V_25C.lib", "RM_IHPSG13_1P_256x32_c2_bm_bist_typ_1p20V_25C.lib", "TT")

# ------------------------------------------------------------------
# 5. Post-RCX 2-FF Synchronizer Settling Time & Metastability MTBF Physics
# ------------------------------------------------------------------
print("=== [5/5] 2-FF Synchronizer Settling Time & Metastability MTBF (60 MHz, 10 MHz async) ===")
sync_stage1_cells = [
    "_38804_", "_38808_", "_38809_",
    "_38874_", "_38875_", "_38876_", "_38877_",
    "_38878_", "_38879_", "_38880_", "_38881_",
    "_38882_", "_38883_", "_38884_", "_38885_",
    "_38886_", "_38887_", "_38888_", "_38889_",
]
cell_list = " ".join(sync_stage1_cells)

# Parse exact sg13cmos5l_dfrbpq_1 setup + hold window T_W from slow lib
lib_txt = (std_dir / "sg13cmos5l_stdcell_slow_1p08V_125C.lib").read_text()
c0 = lib_txt.find("cell (sg13cmos5l_dfrbpq_1)")
c1 = lib_txt.find("cell (", c0 + 10)
cblk = lib_txt[c0:c1]

def max_constraint_ns(blk: str, ttype: str) -> float:
    p = blk.find(f"timing_type : {ttype};")
    assert p >= 0, f"missing {ttype}"
    sub = blk[p : p + 1200]
    vals = []
    for m in re.finditer(r"values\s*\(([^)]+)\)", sub, re.S):
        nums = [float(x) for x in re.findall(r"-?[0-9]+\.[0-9]+(?:[eE][+-]?[0-9]+)?|-?[0-9]+", m.group(1))]
        # Mid-range realistic cell transition index (exclude extreme 2.5 ns corner slew): take 2nd row/col?
        # Even better: report both nominal-slew corner (index 0,0 -> 18.6ps/18.6ps) and mid-slew (index 1,1 -> 516ps)
        if len(nums) >= 6:
            vals.append(nums[5]) # row 1 (0.516 ns data), col 1 (0.516 ns clk)
    return max(vals) if vals else 0.0

t_setup_lib_ns = max_constraint_ns(cblk, "setup_rising")
t_hold_lib_ns = max_constraint_ns(cblk, "hold_rising")
tw_ns = round(max(0.05, abs(t_setup_lib_ns) + abs(t_hold_lib_ns)), 4)
# Also record conservative datasheet aperture T_W = 0.25 ns (250 ps)
tw_conservative_s = max(tw_ns, 0.25) * 1e-9

sync_corners = []
f_clk = 60e6
f_data = 10e6  # Worst-case 10BASE-T async transition rate
sec_per_year = 365.25 * 86400.0
taus_ps = [40, 80, 120, 180]

for cname, clib, slib in [
    ("slow_1p08V_125C", "sg13cmos5l_stdcell_slow_1p08V_125C.lib", "RM_IHPSG13_1P_256x32_c2_bm_bist_slow_1p08V_125C.lib"),
    ("typ_1p20V_25C",   "sg13cmos5l_stdcell_typ_1p20V_25C.lib",   "RM_IHPSG13_1P_256x32_c2_bm_bist_typ_1p20V_25C.lib"),
    ("fast_1p32V_m40C", "sg13cmos5l_stdcell_fast_1p32V_m40C.lib", "RM_IHPSG13_1P_256x32_c2_bm_bist_fast_1p32V_m55C.lib"),
]:
    tcl = base_load_tcl(std_dir / clib, sram_dir / slib, 16.666667, 0.95, 1.05) + f"""
set _sp [find_timing_paths -from [get_cells {{{cell_list}}}] -path_delay max -group_path_count 1]
set _p [lindex $_sp 0]
puts "SYNC_SLACK [get_property $_p slack]"
puts "SYNC_START [get_property [get_property $_p startpoint] full_name]"
puts "SYNC_END   [get_property [get_property $_p endpoint] full_name]"
report_checks -from [get_cells {{{cell_list}}}] -path_delay max -group_path_count 1 -fields {{slew cap}} -digits 4
exit
"""
    out = run_sta(tcl, f"sync:{cname}")
    # get_property slack returns Liberty units (ns)
    t_res_ns = round(parse_wns(out, "SYNC_SLACK"), 4)
    # Note: OpenSTA slack already subtracts clock uncertainty (0.25 ns) and setup time and ±5% OCV!
    sm = re.search(r"^SYNC_START\s+(\S+)", out, re.M)
    em = re.search(r"^SYNC_END\s+(\S+)", out, re.M)
    mtbf_grid = {}
    for tau_ps in taus_ps:
        tau_s = tau_ps * 1e-12
        # log10(MTBF_yr) = (t_res / tau) * log10(e) - log10(T_W * f_clk * f_data * sec_per_year)
        log10_mtbf_yr = ((t_res_ns * 1e-9) / tau_s) * math.log10(math.e) - math.log10(
            tw_conservative_s * f_clk * f_data * sec_per_year
        )
        mtbf_grid[f"tau_{tau_ps}ps"] = round(log10_mtbf_yr, 2)
    sync_corners.append({
        "corner": cname,
        "worst_t_res_ns": t_res_ns,
        "worst_startpoint": sm.group(1) if sm else "",
        "worst_endpoint": em.group(1) if em else "",
        "log10_mtbf_years_at_tw_250ps": mtbf_grid,
    })
    print(f"  [{cname:16s}] t_res={t_res_ns:.3f} ns ({sm.group(1) if sm else '?'} -> {em.group(1) if em else '?'}) | log10(MTBF_yr): {mtbf_grid}")

report = {
    "tool": "OpenSTA 3.1.0",
    "netlist": "tt_submission/tt_um_chronos.v",
    "parasitics": "tt_submission/tt_um_chronos.nom.spef",
    "base_sdc": "runs/wokwi/58-openroad-stapostpnr/nom_slow_1p08V_125C/resolved.sdc",
    "all_1p2v_corners_pass_60mhz": all(r["pass_60mhz"] for r in pvt_results[:3]),
    "all_6_corners_pass_60mhz": all(r["pass_60mhz"] for r in pvt_results),
    "pvt_6corner_sweep": pvt_results,
    "ocv_thermal_gradient_sweep": ocv_results,
    "clock_jitter_supply_droop_sweep": {
        "corner": "slow_1p08V_125C",
        "period_ns": 16.666667,
        "ocv_derate_pct": 5,
        "negative_control_found": neg_ctrl_found,
        "points": jitter_results,
    },
    "pcb_capacitive_load_sweep": {
        "scope_note": "Tests digital core macro output buffers via set_load on uo_out[*]/uio_out[*]; on fabricated Tiny Tapeout silicon, external PCB loads sit behind the TT mux/IO pad ring.",
        "slow_1p08V_125C": load_ss,
        "typ_1p20V_25C": load_tt,
    },
    "synchronizer_mtbf_physics": {
        "f_clk_hz": f_clk,
        "f_data_hz": f_data,
        "dfrbpq_1_setup_mid_slew_ns": round(t_setup_lib_ns, 4),
        "dfrbpq_1_hold_mid_slew_ns": round(t_hold_lib_ns, 4),
        "dfrbpq_1_tw_lib_ns": tw_ns,
        "tw_conservative_used_ns": round(tw_conservative_s * 1e9, 4),
        "tau_sweep_ps": taus_ps,
        "note": "t_res is the post-RCX worst slack across all 19 stage-1 sync FFs (_38804_, _38808_, _38809_, _38874_.._38889_) at 60 MHz with +/-5% OCV and 0.25 ns setup uncertainty already deducted.",
        "corners": sync_corners,
    },
}

out_json.write_text(json.dumps(report, indent=2) + "\n")
print(f"WROTE {out_json} ({out_json.stat().st_size} bytes)")
PY