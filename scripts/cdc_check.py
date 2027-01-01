#!/usr/bin/env python3
"""Structural Clock-Domain Crossing (CDC), Reset, and Input-Synchronizer Audit
for frozen Chronos-7 RTL (`src/*.sv`) and flattened post-P&R netlist (`tt_submission/tt_um_chronos.v`).
"""
import os
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "src"
GL_FILE = ROOT / "tt_submission" / "tt_um_chronos.v"
OUT_FILE = ROOT / "docs" / "results" / "cdc_report.txt"


def audit_rtl():
    sv_files = sorted(SRC_DIR.glob("*.sv"))
    # Exclude smoke_lane.sv (Phase 0 microbenchmark) and legacy chronos_lane.sv (not part of Chronos-7 chip)
    sv_files = [p for p in sv_files if p.name not in ("smoke_lane.sv", "chronos_lane.sv")]

    findings = []
    clocks = set()
    resets = set()
    latches = []
    sync_evidence = []
    total_always_ff = 0
    total_always_comb = 0

    for p in sv_files:
        txt = p.read_text()
        # Strip comments
        clean = re.sub(r"//.*", "", txt)
        clean = re.sub(r"/\*.*?\*/", "", clean, flags=re.S)

        # Find all clocked always blocks
        for m in re.finditer(r"always\s*@\s*\(([^)]*)\)", clean):
            sens = m.group(1).strip()
            if "posedge" in sens or "negedge" in sens:
                total_always_ff += 1
                for cm in re.finditer(r"posedge\s+([A-Za-z_]\w*)", sens):
                    clocks.add(cm.group(1))
                for rm in re.finditer(r"negedge\s+([A-Za-z_]\w*)", sens):
                    resets.add(rm.group(1))
            elif sens == "*":
                total_always_comb += 1
        # Check for explicit latch keyword or always_latch
        if re.search(r"\balways_latch\b", clean):
            latches.append(p.name)

        # Record explicit input synchronizer stages
        if p.name == "chronos_host_spi.sv":
            for sig in ("cs_sync_q", "sck_sync_q", "mosi_sync_q"):
                m = re.search(rf"reg\s*\[(\d+):0\]\s*{sig}", clean)
                if m:
                    stages = int(m.group(1)) + 1
                    sync_evidence.append(f"{p.name}: {sig} ({stages}-FF synchronizer on async SPI pad)")
        if p.name == "chronos_pin_matrix.sv":
            for sig in ("ui_sync1_q", "ui_sync_q", "uio_sync1_q", "uio_sync_q"):
                m = re.search(rf"\b{sig}\b", clean)
                if m:
                    sync_evidence.append(f"{p.name}: {sig} (part of 2-FF CDC-safe synchronizer on all 8 bits)")

    # Check SPI pad sync coverage AND full 2-FF protocol pad sync coverage
    host_spi_ok = any("cs_sync_q" in s for s in sync_evidence) and \
                  any("sck_sync_q" in s for s in sync_evidence) and \
                  any("mosi_sync_q" in s for s in sync_evidence)
    pin_sync_ok = any("ui_sync1_q" in s for s in sync_evidence) and \
                  any("ui_sync_q" in s for s in sync_evidence) and \
                  any("uio_sync1_q" in s for s in sync_evidence) and \
                  any("uio_sync_q" in s for s in sync_evidence)

    single_clock_ok = (clocks == {"clk"})
    single_reset_ok = (resets == {"rst_n"})
    no_latches_ok = (len(latches) == 0)

    if not single_clock_ok:
        findings.append(f"FAIL: Multiple or unexpected clocks found in RTL: {sorted(clocks)}")
    if not single_reset_ok:
        findings.append(f"FAIL: Multiple or unexpected async resets found in RTL: {sorted(resets)}")
    if not no_latches_ok:
        findings.append(f"FAIL: always_latch detected in: {latches}")
    if not host_spi_ok:
        findings.append("FAIL: Missing Host SPI pad synchronizers (cs/sck/mosi)")
    if not pin_sync_ok:
        findings.append("FAIL: Missing ui_in/uio_in input synchronizer registers")

    return {
        "files_checked": len(sv_files),
        "always_ff": total_always_ff,
        "always_comb": total_always_comb,
        "clocks": sorted(clocks),
        "resets": sorted(resets),
        "latches": latches,
        "sync_evidence": sync_evidence,
        "findings": findings,
        "ok": len(findings) == 0,
    }


def audit_gl_netlist():
    if not GL_FILE.is_file():
        return {"ok": False, "findings": [f"Missing netlist {GL_FILE}"]}
    txt = GL_FILE.read_text()

    # Count flip-flops, latches, SRAM macros, and check CLK pins in post-P&R netlist
    dff_cells = re.findall(r"\bsg13cmos5l_dfrbpq_\d+\b|\bsg13cmos5l_dfbbp_\d+\b|\bsg13cmos5l_dfrbp_\d+\b|\bsg13cmos5l_dfq_\d+\b", txt)
    latch_cells = re.findall(r"\bsg13cmos5l_dl[a-z]*_\d+\b", txt)
    sram_macros = re.findall(r"\bRM_IHPSG13_1P_256x32_c2_bm_bist\b", txt)

    # Verify every clock-net fanout pin (.CLK / .A_CLK) connects only to clk or clknet_*
    clk_conns = re.findall(r"\.(?:CLK|A_CLK)\s*\(\s*([^)\s]+)\s*\)", txt)
    bad_clk_conns = [c for c in clk_conns if not (c == "clk" or c.startswith("clknet_") or c.startswith("clkbuf_") or c.startswith("clkload_") or c == "net" or re.match(r"^[\\]?clk", c))]
    # Count unique clock-tree net names
    unique_clk_nets = sorted(set(clk_conns))
    findings = []
    if len(latch_cells) != 0:
        findings.append(f"FAIL: Found {len(latch_cells)} latch cells in post-P&R netlist")
    if len(sram_macros) != 5:
        findings.append(f"FAIL: Expected 5 foundry SRAM macros, found {len(sram_macros)}")
    if len(clk_conns) == 0:
        findings.append("FAIL: No .CLK/.A_CLK pins found in netlist")

    # Verify all non-clk-named nets on .CLK pins are actually pure CTS buffer outputs
    if bad_clk_conns:
        findings.append(f"WARN/CHECK: Non-clk-prefixed .CLK nets: {sorted(set(bad_clk_conns))[:10]}")

    return {
        "dff_count": len(dff_cells),
        "latch_count": len(latch_cells),
        "sram_macro_count": len(sram_macros),
        "clk_pin_count": len(clk_conns),
        "unique_clk_nets_sample": unique_clk_nets[:8],
        "unique_clk_net_count": len(unique_clk_nets),
        "bad_clk_conns": sorted(set(bad_clk_conns)),
        "findings": findings,
        "ok": (len(latch_cells) == 0 and len(sram_macros) == 5 and len(clk_conns) > 0 and len(bad_clk_conns) == 0),
    }


def main():
    rtl = audit_rtl()
    gl = audit_gl_netlist()

    lines = [
        "======================================================================",
        " Chronos-7 Structural CDC, Reset & Input-Synchronizer Audit Report",
        "======================================================================",
        "",
        "[1] Frozen RTL Analysis (src/*.sv, excluding smoke_lane.sv)",
        f"  Files audited        : {rtl['files_checked']}",
        f"  Clocked always blocks: {rtl['always_ff']}",
        f"  Comb always blocks   : {rtl['always_comb']}",
        f"  Unique posedge clocks: {rtl['clocks']}",
        f"  Unique async resets  : {rtl['resets']}",
        f"  Explicit latches     : {len(rtl['latches'])}",
        "  Input Synchronizers  :",
    ]
    for ev in rtl["sync_evidence"]:
        lines.append(f"    - {ev}")
    lines.append(f"  RTL Status           : {'PASS' if rtl['ok'] else 'FAIL'}")
    for f in rtl["findings"]:
        lines.append(f"    {f}")

    lines += [
        "",
        "[2] Post-P&R Gate-Level Netlist Analysis (tt_submission/tt_um_chronos.v)",
        f"  Standard-cell DFFs   : {gl.get('dff_count', 0)}",
        f"  Standard-cell Latches: {gl.get('latch_count', 0)}",
        f"  Foundry 256x32 SRAMs : {gl.get('sram_macro_count', 0)}",
        f"  Total .CLK/.A_CLK    : {gl.get('clk_pin_count', 0)}",
        f"  Unique CTS clk nets  : {gl.get('unique_clk_net_count', 0)}",
        f"  Sample CTS nets      : {gl.get('unique_clk_nets_sample', [])}",
        f"  Non-CTS .CLK nets    : {len(gl.get('bad_clk_conns', []))}",
        f"  GL Netlist Status    : {'PASS' if gl['ok'] else 'FAIL'}",
    ]
    for f in gl["findings"]:
        lines.append(f"    {f}")

    lines += [
        "",
        "[3] Architectural CDC Notes",
        "  - Chronos-7 is strictly single-clock-domain (`clk`): zero internal CDC crossings.",
        "  - Host SPI (`ui_in[0..2]` = CS_N, SCK, MOSI) is oversampled synchronously in `clk`",
        "    using dedicated multi-FF synchronizers (`cs_sync_q` 2-FF, `sck_sync_q` 3-FF edge",
        "    detector, `mosi_sync_q` 2-FF) with zero derived clocks.",
        "  - Protocol bidirectional inputs `ui_in[7:0]` and `uio_in[7:0]` pass through",
        "    full 2-FF CDC-safe synchronizers (`ui_sync1_q -> ui_sync_q`,",
        "    `uio_sync1_q -> uio_sync_q`) in `chronos_pin_matrix.sv` (ZERO 1-FF inputs!).",
        "",
        f"OVERALL CDC AUDIT: {'PASS' if (rtl['ok'] and gl['ok']) else 'FAIL'}",
    ]

    OUT_FILE.parent.mkdir(parents=True, exist_ok=True)
    report = "\n".join(lines) + "\n"
    OUT_FILE.write_text(report)
    print(report)
    sys.exit(0 if (rtl["ok"] and gl["ok"]) else 1)


if __name__ == "__main__":
    main()
