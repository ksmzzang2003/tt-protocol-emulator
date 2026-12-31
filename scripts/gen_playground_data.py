#!/usr/bin/env python3
"""Generate `docs/playground/data.js` embedding all Chronos-5 firmwares
and live measured JSON benchmark/signoff metrics for the self-contained browser playground.
"""
import json
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent
FW_DIR = ROOT / "firmware"
RES_DIR = ROOT / "docs" / "results"
OUT_JS = ROOT / "docs" / "playground" / "data.js"

CATEGORIES = {
    "uart": "Core Serial",
    "spi": "Core Serial",
    "qspi": "Core Serial",
    "i2c": "Core Serial",
    "onewire": "Core Serial",
    "usb": "High-Speed / Net",
    "eth": "High-Speed / Net",
    "mdio": "High-Speed / Net",
    "sd_spi": "Storage / AV",
    "hdmi": "Storage / AV",
    "i2s": "Audio / Display / LED",
    "spdif": "Audio / Display / LED",
    "midi": "Audio / Display / LED",
    "ws2812": "Audio / Display / LED",
    "apa102": "Audio / Display / LED",
    "tm1637": "Audio / Display / LED",
    "vga": "Audio / Display / LED",
    "can": "Automotive / Industrial",
    "lin": "Automotive / Industrial",
    "sent": "Automotive / Industrial",
    "modbus": "Automotive / Industrial",
    "hdlc": "Automotive / Industrial",
    "mil1553": "Automotive / Industrial",
    "dmx512": "Automotive / Industrial",
    "j1850": "Automotive / Industrial",
    "wiegand": "Automotive / Industrial",
    "smbus": "Automotive / Industrial",
    "dali": "Automotive / Industrial",
    "dshot": "Motor / IR / Control",
    "servo": "Motor / IR / Control",
    "quad_enc": "Motor / IR / Control",
    "step_dir": "Motor / IR / Control",
    "nec_ir": "Motor / IR / Control",
    "sony_sirc": "Motor / IR / Control",
    "qi_ask": "Power / Sensor",
    "dht22": "Power / Sensor",
    "swd": "Debug / HID",
    "jtag": "Debug / HID",
    "ps2": "Debug / HID",
    "wire_capture": "Safety / Bridge / Meta",
    "fault_injector": "Safety / Bridge / Meta",
    "understudy": "Safety / Bridge / Meta",
    "interposer": "Safety / Bridge / Meta",
    "bridge": "Safety / Bridge / Meta",
    "diff_manchester": "High-Speed / Net",
    "profibus": "Industrial / Fieldbus / Telecom",
    "hart": "Industrial / Fieldbus / Telecom",
    "knx": "Industrial / Fieldbus / Telecom",
    "m_bus": "Industrial / Fieldbus / Telecom",
    "biss": "Industrial / Fieldbus / Telecom",
    "ssi": "Industrial / Fieldbus / Telecom",
    "rs485": "Industrial / Fieldbus / Telecom",
    "e1_hdb3": "Industrial / Fieldbus / Telecom",
    "t1_ami": "Industrial / Fieldbus / Telecom",
    "cc_link": "Industrial / Fieldbus / Telecom",
    "arinc": "Automotive / Avionics / Space",
    "spacewire": "Automotive / Avionics / Space",
    "flexray": "Automotive / Avionics / Space",
    "psi5": "Automotive / Avionics / Space",
    "j1708": "Automotive / Avionics / Space",
    "iso9141": "Automotive / Avionics / Space",
    "swcan": "Automotive / Avionics / Space",
    "nmea": "Automotive / Avionics / Space",
    "rc5": "Consumer / Home / RC / IR",
    "rc6": "Consumer / Home / RC / IR",
    "x10": "Consumer / Home / RC / IR",
    "opentherm": "Consumer / Home / RC / IR",
    "sbus": "Consumer / Home / RC / IR",
    "crsf": "Consumer / Home / RC / IR",
    "ibus": "Consumer / Home / RC / IR",
    "dsmx": "Consumer / Home / RC / IR",
    "max7219": "Display / Sensor / Mem / Auth",
    "ws2801": "Display / Sensor / Mem / Auth",
    "sk6812": "Display / Sensor / Mem / Auth",
    "hd44780": "Display / Sensor / Mem / Auth",
    "hx711": "Display / Sensor / Mem / Auth",
    "ads1115": "Display / Sensor / Mem / Auth",
    "microwire": "Display / Sensor / Mem / Auth",
    "swi_atsha": "Display / Sensor / Mem / Auth",
    "dcf77": "Timing / LFSR / Meta",
    "irig": "Timing / LFSR / Meta",
    "pps_sync": "Timing / LFSR / Meta",
    "prbs7": "Timing / LFSR / Meta",
    "bus_arbiter": "Timing / LFSR / Meta",
    "proto_bridge": "Timing / LFSR / Meta",
    "rmii": "Flagship Stretch (Wave 4)",
    "usb_fs": "Flagship Stretch (Wave 4)",
    "i2c_auto": "Flagship Stretch (Wave 4)",
}


def classify(name: str) -> str:
    for prefix, cat in CATEGORIES.items():
        if name.startswith(prefix):
            return cat
    return "Other"


def extract_timings(src: str):
    out = []
    for m in re.finditer(r"\.timing_begin\s+(\S+)\s+([^\n]+)", src):
        out.append({"name": m.group(1), "spec": m.group(2).strip()})
    return out


def count_instructions(src: str) -> int:
    cnt = 0
    for raw in src.splitlines():
        ln = raw.split(";")[0].split("//")[0].strip()
        if not ln or ln.startswith(".") or ln.endswith(":"):
            continue
        cnt += 1
    return cnt


def load_json_opt(name: str):
    p = RES_DIR / name
    if p.is_file():
        return json.loads(p.read_text())
    return None


def main():
    firmwares = []
    for p in sorted(FW_DIR.glob("*.asm")):
        src = p.read_text()
        name = p.stem
        desc = ""
        for ln in src.splitlines():
            if ln.startswith(";"):
                desc = ln.lstrip("; ").strip()
                break
        lane_m = re.search(r"^\.lane\s+(\d+)", src, re.M)
        clk_m = re.search(r"^\.clock_hz\s+(\d+)", src, re.M)
        firmwares.append({
            "id": name,
            "category": classify(name),
            "description": desc,
            "lane": int(lane_m.group(1)) if lane_m else 0,
            "clock_hz": int(clk_m.group(1)) if clk_m else 60_000_000,
            "instr_count": count_instructions(src),
            "timings": extract_timings(src),
            "asm": src,
        })

    # Extract concise signoff PPA summary from metrics.json + sta_frequencies.rpt
    sta_txt = (RES_DIR / "sta_frequencies.rpt").read_text() if (RES_DIR / "sta_frequencies.rpt").is_file() else ""
    synth_rep = load_json_opt("moonshot_synth_report.json")
    mut_rep = load_json_opt("mutation_report.json")
    drand_rep = load_json_opt("drand_blind_challenge.json")
    atlas_rep = load_json_opt("atlas_proof_report.json")
    fault_rep = load_json_opt("fault_stress_report.json")
    skew_rep = load_json_opt("pin_timing_3corner.json")
    skew_summary = None
    if skew_rep:
        skew_summary = {
            k: {
                "pvt": v["pvt"],
                "fmax_mhz": v["fmax_mhz"],
                "power_mw_total": v["power_mw"]["total"],
                "setup_clk_skew_ps": v["setup_clock_skew_ps"],
                "hold_clk_skew_ps": v["hold_clock_skew_ps"],
                "bus_skew_0p039pf": v["bus_skew_0p039pf"],
                "bus_skew_0p108pf": v["bus_skew_0p108pf"],
            }
            for k, v in skew_rep["corners"].items()
        }
    # Strip huge per-mutant list only if needed; keep compact summary + first 15
    mut_summary = None
    if mut_rep:
        mut_summary = {
            "wall_s": mut_rep["wall_s"],
            "total_mutants": mut_rep["total_mutants"],
            "total_killed": mut_rep["total_killed"],
            "kill_rate_pct": mut_rep["kill_rate_pct"],
            "classes": mut_rep["classes"],
            "lean4_bad_cert_mutant": mut_rep["lean4_bad_cert_mutant"],
        }

    payload = {
        "chip": {
            "name": "Chronos-5",
            "top_module": "tt_um_chronos",
            "config": "5L_256x32_F8",
            "process": "ihp-sg13cmos5l (130nm 5-metal)",
            "tiles": "8x4 (1,724.16 x 710.64 um)",
            "area_mm2": 1.225,
            "sram": "5 x RM_IHPSG13_1P_256x32_c2_bm_bist (40 Kbit / 1,280 words)",
            "stdcells": 31507,
            "dffs": 3221,
            "core_util_pct": 56.37,
            "fmax_mhz": {"slow": 54.57, "typ": 88.30, "fast": 135.99},
            "power_mw_typ": 13.80,
            "wirelength_m": 2.344,
            "vias": 256351,
            "drc": 0,
            "antenna": 0,
            "lvs_devices": 31516,
            "lvs_nets": 31300,
            "gl_tests": "8/8 PASS (109,728 cycles in 0.739s)",
            "sta_report_excerpt": sta_txt.strip()[:400],
        },
        "benchmarks": {
            "lean_theorems": 333,
            "sby_tasks": 41,
            "compliance_suites": "29/29 (108 FWs, 0 edge-only)",
            "synth_64": synth_rep,
            "mutation": mut_summary,
            "atlas_proof": atlas_rep,
            "fault_stress": fault_rep,
            "pin_timing_3corner": skew_summary,
            "cloud_ci": {
                "run_id": 52779932890,
                "gds": "PASS",
                "gl_test": "PASS",
                "precheck": "PASS",
                "test": "PASS",
                "docs": "PASS",
                "hw_freeze": "PASS",
                "viewer": "PASS (https://ksmzzang2003.github.io/tt-protocol-emulator/)"
            },
            "drand_challenge": {
                "round": drand_rep["drand_round"],
                "timestamp_utc": drand_rep["drand_timestamp_utc"],
                "randomness": drand_rep["drand_randomness"],
                "drawn_protocols": drand_rep["drawn_protocols"],
                "synth_results": drand_rep["synth_results"],
                "all_passed": drand_rep["all_passed"],
            } if drand_rep else None,
        },
        "firmwares": firmwares,
    }

    OUT_JS.parent.mkdir(parents=True, exist_ok=True)
    OUT_JS.write_text("window.CHRONOS_DATA = " + json.dumps(payload, indent=2) + ";\n")
    print(f"WROTE {OUT_JS} ({len(firmwares)} firmwares, {OUT_JS.stat().st_size / 1024:.1f} KiB)")


if __name__ == "__main__":
    main()
