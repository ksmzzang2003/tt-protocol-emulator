#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STA_DIR="$(ls -d "$ROOT"/runs/wokwi/*-openroad-stapostpnr | tail -n 1)"
OUT_JSON="$ROOT/docs/results/pin_timing_3corner.json"

mkdir -p "$(dirname "$OUT_JSON")"

python3 - "$STA_DIR" "$OUT_JSON" <<'PY'
import json
import pathlib
import re
import sys

sta_dir = pathlib.Path(sys.argv[1])
out_json = pathlib.Path(sys.argv[2])

CORNERS = [
    ("slow", "nom_slow_1p08V_125C", "1.08 V, 125 °C (SS)"),
    ("typ",  "nom_typ_1p20V_25C",   "1.20 V, 25 °C (TT)"),
    ("fast", "nom_fast_1p32V_m40C", "1.32 V, -40 °C (FF)"),
]

def parse_frequencies(path: pathlib.Path) -> dict:
    freqs = {}
    txt = path.read_text()
    for m in re.finditer(r"(nom_[A-Za-z0-9_]+)\s*│\s*([0-9.]+)", txt):
        freqs[m.group(1)] = float(m.group(2))
    return freqs

def parse_skew(path: pathlib.Path, key: str) -> float:
    txt = path.read_text()
    m = re.search(rf"(-?[0-9.]+)\s+{re.escape(key)}\s+skew", txt)
    return round(float(m.group(1)) * 1000.0, 2) if m else 0.0

def parse_power_mw(path: pathlib.Path) -> dict:
    txt = path.read_text()
    out = {}
    for grp in ("Sequential", "Combinational", "Clock", "Macro", "Total"):
        m = re.search(rf"^{grp}\s+[0-9.eE+-]+\s+[0-9.eE+-]+\s+[0-9.eE+-]+\s+([0-9.eE+-]+)", txt, re.M)
        if m:
            out[grp.lower()] = round(float(m.group(1)) * 1000.0, 3)
    return out

def extract_block(text: str, start_idx: int) -> str:
    depth = 0
    started = False
    for i in range(start_idx, len(text)):
        if text[i] == "{":
            depth += 1
            started = True
        elif text[i] == "}":
            depth -= 1
            if started and depth == 0:
                return text[start_idx : i + 1]
    return text[start_idx:]

def parse_values_list(block: str, key: str) -> list:
    m = re.search(rf"{key}\([^)]+\)\s*\{{\s*.*?values\(\"([^\"]+)\"\)", block, re.S)
    if not m:
        return []
    return [float(x.strip()) for x in m.group(1).split(",") if x.strip()]

def parse_lib(path: pathlib.Path) -> dict:
    txt = path.read_text()
    clk_info = {}
    outputs = {}
    inputs = {}

    for m in re.finditer(r'pin\("([^"]+)"\)\s*\{', txt):
        pname = m.group(1)
        blk = extract_block(txt, m.start())
        if pname == "clk":
            cap_m = re.search(r"capacitance\s*:\s*([0-9.]+)", blk)
            clk_info["cap_pf"] = float(cap_m.group(1)) if cap_m else None
            for ttype in ("min_clock_tree_path", "max_clock_tree_path"):
                tm = re.search(rf"timing\(\)\s*\{{[^{{}}]*timing_type\s*:\s*{ttype};(.*?)(?=timing\(\)|\Z)", blk, re.S)
                if tm:
                    r = parse_values_list(tm.group(1), "cell_rise")
                    f = parse_values_list(tm.group(1), "cell_fall")
                    clk_info[ttype + "_ps"] = {
                        "rise": round(r[0] * 1000.0, 2) if r else None,
                        "fall": round(f[0] * 1000.0, 2) if f else None,
                    }
        elif pname.startswith(("uo_out[", "uio_out[", "uio_oe[")):
            cap_m = re.search(r"capacitance\s*:\s*([0-9.]+)", blk)
            cr = parse_values_list(blk, "cell_rise")
            cf = parse_values_list(blk, "cell_fall")
            rt = parse_values_list(blk, "rise_transition")
            ft = parse_values_list(blk, "fall_transition")
            idx_list = re.search(r'index_1\("([^"]+)"\)', blk)
            loads = [float(x.strip()) for x in idx_list.group(1).split(",")] if idx_list else []
            # Index 2 = 0.039 pF nominal load; Index 4 = 0.108 pF heavy load
            outputs[pname] = {
                "cap_pf": float(cap_m.group(1)) if cap_m else None,
                "loads_pf": loads,
                "load_0p039pf": {
                    "cell_rise_ps": round(cr[2] * 1000.0, 2),
                    "cell_fall_ps": round(cf[2] * 1000.0, 2),
                    "rise_slew_ps": round(rt[2] * 1000.0, 2),
                    "fall_slew_ps": round(ft[2] * 1000.0, 2),
                },
                "load_0p108pf": {
                    "cell_rise_ps": round(cr[4] * 1000.0, 2),
                    "cell_fall_ps": round(cf[4] * 1000.0, 2),
                    "rise_slew_ps": round(rt[4] * 1000.0, 2),
                    "fall_slew_ps": round(ft[4] * 1000.0, 2),
                },
            }
        elif pname.startswith(("ui_in[", "uio_in[")):
            pin_rec = {}
            for ttype in ("setup_rising", "hold_rising"):
                tm = re.search(rf"timing\(\)\s*\{{[^{{}}]*timing_type\s*:\s*{ttype};(.*?)(?=timing\(\)|\Z)", blk, re.S)
                if tm:
                    r = parse_values_list(tm.group(1), "rise_constraint")
                    f = parse_values_list(tm.group(1), "fall_constraint")
                    pin_rec[ttype + "_ps"] = {
                        "rise": round(r[0] * 1000.0, 2) if r else None,
                        "fall": round(f[0] * 1000.0, 2) if f else None,
                    }
            inputs[pname] = pin_rec

    def bus_skew(pins: list, load_key: str) -> dict:
        rises = [outputs[p][load_key]["cell_rise_ps"] for p in pins]
        falls = [outputs[p][load_key]["cell_fall_ps"] for p in pins]
        return {
            "count": len(pins),
            "rise_min_ps": min(rises),
            "rise_max_ps": max(rises),
            "rise_skew_ps": round(max(rises) - min(rises), 2),
            "fall_min_ps": min(falls),
            "fall_max_ps": max(falls),
            "fall_skew_ps": round(max(falls) - min(falls), 2),
        }

    uo_pins = [f"uo_out[{i}]" for i in range(8)]
    uio_out_pins = [f"uio_out[{i}]" for i in range(8)]
    uio_oe_pins = [f"uio_oe[{i}]" for i in range(8)]
    all_out_pins = uo_pins + uio_out_pins + uio_oe_pins

    worst_setup_ps = max(
        max(v["setup_rising_ps"]["rise"], v["setup_rising_ps"]["fall"])
        for v in inputs.values()
        if "setup_rising_ps" in v
    )
    worst_hold_ps = max(
        max(v["hold_rising_ps"]["rise"], v["hold_rising_ps"]["fall"])
        for v in inputs.values()
        if "hold_rising_ps" in v
    )

    return {
        "clk": clk_info,
        "input_worst_setup_rising_ps": worst_setup_ps,
        "input_worst_hold_rising_ps": worst_hold_ps,
        "bus_skew_0p039pf": {
            "uo_out": bus_skew(uo_pins, "load_0p039pf"),
            "uio_out": bus_skew(uio_out_pins, "load_0p039pf"),
            "uio_oe": bus_skew(uio_oe_pins, "load_0p039pf"),
            "all_24_outputs": bus_skew(all_out_pins, "load_0p039pf"),
        },
        "bus_skew_0p108pf": {
            "uo_out": bus_skew(uo_pins, "load_0p108pf"),
            "uio_out": bus_skew(uio_out_pins, "load_0p108pf"),
            "uio_oe": bus_skew(uio_oe_pins, "load_0p108pf"),
            "all_24_outputs": bus_skew(all_out_pins, "load_0p108pf"),
        },
        "outputs": outputs,
        "inputs": inputs,
    }

freqs = parse_frequencies(sta_dir / "frequencies.rpt")
result = {
    "source": f"{sta_dir.relative_to(sta_dir.parents[2])} (post-RCX flat 5-metal IHP SG13CMOS5L)",
    "top_module": "tt_um_chronos",
    "registered_outputs": True,
    "registered_output_source": "src/chronos_pin_matrix.sv (uo_out, uio_out, uio_oe clocked on posedge clk)",
    "corners": {},
}

for short, name, pvt in CORNERS:
    cdir = sta_dir / name
    lib_data = parse_lib(cdir / f"tt_um_chronos__{name}.lib")
    result["corners"][short] = {
        "corner_name": name,
        "pvt": pvt,
        "fmax_mhz": freqs.get(name),
        "setup_clock_skew_ps": parse_skew(cdir / "skew.max.rpt", "setup"),
        "hold_clock_skew_ps": parse_skew(cdir / "skew.min.rpt", "hold"),
        "power_mw": parse_power_mw(cdir / "power.rpt"),
        **lib_data,
    }

out_json.write_text(json.dumps(result, indent=2) + "\n")
print(f"WROTE {out_json} ({out_json.stat().st_size} bytes)")
for short, name, pvt in CORNERS:
    c = result["corners"][short]
    s39 = c["bus_skew_0p039pf"]
    print(
        f"  [{short:4s}] fmax={c['fmax_mhz']:.4f} MHz | power={c['power_mw']['total']:.2f} mW | "
        f"clk_skew={c['setup_clock_skew_ps']:.1f}/{c['hold_clock_skew_ps']:.1f} ps | "
        f"pin_skew@39fF uo={s39['uo_out']['rise_skew_ps']:.1f}r/{s39['uo_out']['fall_skew_ps']:.1f}f ps, "
        f"uio={s39['uio_out']['rise_skew_ps']:.1f}r/{s39['uio_out']['fall_skew_ps']:.1f}f ps, "
        f"oe={s39['uio_oe']['rise_skew_ps']:.1f}r/{s39['uio_oe']['fall_skew_ps']:.1f}f ps, "
        f"all24={s39['all_24_outputs']['rise_skew_ps']:.1f}r/{s39['all_24_outputs']['fall_skew_ps']:.1f}f ps"
    )
PY
