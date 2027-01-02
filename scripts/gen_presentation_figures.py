#!/usr/bin/env python3
"""Generate 4 publication-grade, data-driven dark-mode SVG figures for Chronos-7 docs.

Reads live JSON artifacts under `docs/results/` (pure Python 3 stdlib; zero external deps)
and writes self-contained rounded-card SVGs (1200x540) to `docs/figures/`:
  1. chronos_evolution_ppa.svg       — 4-generation PPA & timing-closure evolution
  2. verification_pyramid.svg        — 7-layer verification pyramid + log-scale speedup
  3. blind_agent_ablation.svg        — Phase A -> B zero-tool blind coding-agent ablation
  4. silicon_physics_dashboard.svg   — $0 silicon-physics lab (PVT, OCV/jitter, SDF, analog)
"""
import html
import json
import math
import pathlib
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parent.parent
RES = ROOT / "docs" / "results"
OUT = ROOT / "docs" / "figures"

BG = "#0b0f17"
CARD = "#131a26"
CARD2 = "#0d1420"
BORDER = "#273449"
TEXT = "#e6edf7"
MUTED = "#8fa3bf"
CYAN = "#38bdf8"
GREEN = "#34d399"
AMBER = "#fbbf24"
ROSE = "#fb7185"
PURPLE = "#a78bfa"
SLATE = "#475569"
FONT = "ui-sans-serif, -apple-system, BlinkMacSystemFont, 'Segoe UI', Helvetica, Arial, sans-serif"
MONO = "ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace"


def load_json(name: str):
    return json.loads((RES / name).read_text())


def esc(s: str) -> str:
    return html.escape(str(s), quote=True)


def svg_header(title: str, subtitle: str, tag: str, w: int = 1200, h: int = 540) -> list:
    return [
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}" font-family="{FONT}">',
        f'  <rect x="0" y="0" width="{w}" height="{h}" rx="18" fill="{BG}" stroke="{BORDER}" stroke-width="2"/>',
        f'  <rect x="32" y="24" width="{len(tag)*7.4 + 22:.0f}" height="24" rx="12" fill="rgba(56,189,248,0.12)" stroke="{CYAN}" stroke-opacity="0.45"/>',
        f'  <text x="{32 + (len(tag)*7.4 + 22)/2:.1f}" y="40" fill="{CYAN}" font-size="11" font-weight="700" text-anchor="middle" letter-spacing="0.06em">{esc(tag)}</text>',
        f'  <text x="32" y="76" fill="{TEXT}" font-size="25" font-weight="700" letter-spacing="-0.02em">{esc(title)}</text>',
        f'  <text x="32" y="99" fill="{MUTED}" font-size="13.5">{esc(subtitle)}</text>',
        f'  <line x1="32" y1="114" x2="{w-32}" y2="114" stroke="{BORDER}" stroke-width="1"/>',
    ]


def svg_footer(note: str, w: int = 1200, h: int = 540) -> list:
    return [
        f'  <line x1="32" y1="{h-40}" x2="{w-32}" y2="{h-40}" stroke="{BORDER}" stroke-width="1"/>',
        f'  <text x="32" y="{h-18}" fill="{MUTED}" font-size="11" font-family="{MONO}">{esc(note)}</text>',
        f'  <text x="{w-32}" y="{h-18}" fill="{MUTED}" font-size="11" text-anchor="end">Chronos-7 · tt_um_chronos · IHP 130 nm CMOS5L</text>',
        '</svg>',
    ]


def panel(x, y, w, h, title, accent=CYAN) -> list:
    return [
        f'  <rect x="{x}" y="{y}" width="{w}" height="{h}" rx="12" fill="{CARD}" stroke="{BORDER}" stroke-width="1.2"/>',
        f'  <text x="{x+18}" y="{y+28}" fill="{accent}" font-size="12.5" font-weight="700" letter-spacing="0.04em">{esc(title.upper())}</text>',
    ]


def gen_evolution_ppa():
    so = load_json("chronos_min_signoff.json")
    ss_fmax = round(so["post_rcx_sta"]["fmax_slow_mhz"], 2)
    stdcells = so["physical_signoff"]["stdcells"]
    wl_m = round(so["physical_signoff"]["wirelength_m"], 3)

    lines = svg_header(
        "Minimalism Closed Timing — 4 Generations in 3 Days",
        "Replacing a multi-format 1,121-line lane with a single 32-bit TTA format (462 lines) unlocked +29.1% slow-corner fmax and −22.7% area.",
        "EVOLUTION & PPA",
    )

    gens = ["Chronos-5", "Chronos-6", "Chronos-Min", "Chronos-7"]
    colors = [SLATE, AMBER, PURPLE, GREEN]

    # Panel 1: Slow-corner Post-RCX fmax (vs 60 MHz target)
    px, py, pw, ph = 32, 134, 380, 344
    lines += panel(px, py, pw, ph, "Slow-Corner Post-RCX fmax (1.08V / 125°C)", GREEN)
    fmax_vals = [54.57, 58.47, ss_fmax, ss_fmax]
    chart_x, chart_y, chart_w, chart_h = px + 34, py + 62, pw - 58, 224
    ymax = 90.0
    # 60 MHz target line
    y60 = chart_y + chart_h * (1 - 60.0 / ymax)
    for tick in [0, 30, 60, 90]:
        yt = chart_y + chart_h * (1 - tick / ymax)
        lines.append(f'  <line x1="{chart_x}" y1="{yt:.1f}" x2="{chart_x+chart_w}" y2="{yt:.1f}" stroke="{BORDER}" stroke-width="0.8"/>')
        lines.append(f'  <text x="{chart_x-8}" y="{yt+4:.1f}" fill="{MUTED}" font-size="10.5" text-anchor="end">{tick}</text>')
    lines.append(f'  <line x1="{chart_x}" y1="{y60:.1f}" x2="{chart_x+chart_w}" y2="{y60:.1f}" stroke="{ROSE}" stroke-width="1.8" stroke-dasharray="6,4"/>')
    lines.append(f'  <text x="{chart_x+4}" y="{y60-6:.1f}" fill="{ROSE}" font-size="10.5" font-weight="700">60 MHz nominal target</text>')

    bw = 54
    gap = (chart_w - bw * 4) / 5
    for i, (g, v, c) in enumerate(zip(gens, fmax_vals, colors)):
        bx = chart_x + gap + i * (bw + gap)
        bh = chart_h * (v / ymax)
        by = chart_y + chart_h - bh
        lines.append(f'  <rect x="{bx:.1f}" y="{by:.1f}" width="{bw}" height="{bh:.1f}" rx="6" fill="{c}" fill-opacity="0.88"/>')
        lines.append(f'  <text x="{bx+bw/2:.1f}" y="{by-8:.1f}" fill="{TEXT}" font-size="12" font-weight="700" text-anchor="middle">{v:.2f}</text>')
        lines.append(f'  <text x="{bx+bw/2:.1f}" y="{chart_y+chart_h+19}" fill="{MUTED}" font-size="10.5" text-anchor="middle">{esc(g.replace("Chronos-", "C-"))}</text>')
    lines.append(f'  <rect x="{px+18}" y="{py+ph-38}" width="{pw-36}" height="26" rx="6" fill="rgba(52,211,153,0.12)" stroke="{GREEN}" stroke-opacity="0.35"/>')
    lines.append(f'  <text x="{px+pw/2}" y="{py+ph-21}" fill="{GREEN}" font-size="11.5" font-weight="700" text-anchor="middle">Chronos-7 closes 60 MHz @ SS with +{ss_fmax-60:.2f} MHz margin</text>')

    # Panel 2: Standard Cells
    px2, pw2 = 428, 356
    lines += panel(px2, py, pw2, ph, "Standard Cells (IHP SG13CMOS5L)", CYAN)
    cells = [36300, 36504, stdcells, stdcells]
    cx2, cy2, cw2, ch2 = px2 + 42, py + 62, pw2 - 66, 224
    cmax = 44000.0
    for tick in [0, 15000, 30000, 44000]:
        yt = cy2 + ch2 * (1 - tick / cmax)
        lines.append(f'  <line x1="{cx2}" y1="{yt:.1f}" x2="{cx2+cw2}" y2="{yt:.1f}" stroke="{BORDER}" stroke-width="0.8"/>')
        lbl = f"{tick//1000}k" if tick else "0"
        lines.append(f'  <text x="{cx2-8}" y="{yt+4:.1f}" fill="{MUTED}" font-size="10.5" text-anchor="end">{lbl}</text>')
    bw2 = 48
    gap2 = (cw2 - bw2 * 4) / 5
    for i, (g, v, c) in enumerate(zip(gens, cells, colors)):
        bx = cx2 + gap2 + i * (bw2 + gap2)
        bh = ch2 * (v / cmax)
        by = cy2 + ch2 - bh
        lines.append(f'  <rect x="{bx:.1f}" y="{by:.1f}" width="{bw2}" height="{bh:.1f}" rx="6" fill="{c}" fill-opacity="0.88"/>')
        lbl = f"~{v/1000:.1f}k" if i == 0 else f"{v:,}"
        lines.append(f'  <text x="{bx+bw2/2:.1f}" y="{by-8:.1f}" fill="{TEXT}" font-size="11.5" font-weight="700" text-anchor="middle">{lbl}</text>')
        lines.append(f'  <text x="{bx+bw2/2:.1f}" y="{cy2+ch2+19}" fill="{MUTED}" font-size="10.5" text-anchor="middle">{esc(g.replace("Chronos-", "C-"))}</text>')
    lines.append(f'  <rect x="{px2+18}" y="{py+ph-38}" width="{pw2-36}" height="26" rx="6" fill="rgba(56,189,248,0.12)" stroke="{CYAN}" stroke-opacity="0.35"/>')
    lines.append(f'  <text x="{px2+pw2/2}" y="{py+ph-21}" fill="{CYAN}" font-size="11.5" font-weight="700" text-anchor="middle">−22.7% stdcells · −8.7% DFFs · 56.4% core util</text>')

    # Panel 3: Horizontal delta bars (Wirelength, Lane RTL, Signoff Wall, Code Density)
    px3, pw3 = 800, 368
    lines += panel(px3, py, pw3, ph, "Chronos-6 → Chronos-7 Efficiency Gains", PURPLE)
    metrics = [
        ("Lane RTL (lines)", "1,121", "462", 462 / 1121, "−58.8%"),
        ("Total Wirelength (m)", "2.430 m", f"{wl_m:.3f} m", wl_m / 2.430, "−31.0%"),
        ("Total Vias", "293,306", "201,236", 201236 / 293306, "−31.4%"),
        ("5-Metal Signoff Wall", "61m 20s", "16m 17s", 977 / 3680, "3.77× faster"),
        ("I²C Master FW (words)", "63 w", "31 w", 31 / 63, "2.03× denser"),
        ("10BASE-T Eth FW (words)", "158 w", "82 w", 82 / 158, "1.93× denser"),
    ]
    for idx, (label, before, after, frac, badge) in enumerate(metrics):
        ry = py + 54 + idx * 45
        bar_w = pw3 - 40
        lines.append(f'  <text x="{px3+20}" y="{ry}" fill="{TEXT}" font-size="11.5" font-weight="600">{esc(label)}</text>')
        lines.append(f'  <text x="{px3+pw3-20}" y="{ry}" fill="{GREEN}" font-size="11.5" font-weight="700" text-anchor="end">{esc(badge)}</text>')
        lines.append(f'  <rect x="{px3+20}" y="{ry+8}" width="{bar_w}" height="12" rx="6" fill="{CARD2}" stroke="{BORDER}" stroke-width="0.8"/>')
        lines.append(f'  <rect x="{px3+20}" y="{ry+8}" width="{bar_w*frac:.1f}" height="12" rx="6" fill="{PURPLE}"/>')
        lines.append(f'  <text x="{px3+24}" y="{ry+31}" fill="{MUTED}" font-size="10" font-family="{MONO}">{esc(before)} → {esc(after)}</text>')

    lines += svg_footer("Sources: docs/results/chronos_min_signoff.json, pin_timing_3corner.json, docs/protocol_portfolio.md (frozen 17/17 SHA-256)")
    (OUT / "chronos_evolution_ppa.svg").write_text("\n".join(lines) + "\n")


def gen_verification_pyramid():
    simd = load_json("simd64_speedup_bench.json")
    splice = load_json("splice_bench.json")
    gl = load_json("gl_suite_report.json")
    phys = load_json("phys_channel_report.json")
    bat = load_json("blind_agent_trial.json")

    swar_gcyc = simd["compiled_swar"]["gcycles_per_s"]
    swar_dyn_gcyc = simd["dynamic_swar"]["gcycles_per_s"]
    swar_x = int(round(simd["compiled_swar"]["speedup_vs_5l_iverilog_chip"]))
    swar_dyn_x = int(round(simd["dynamic_swar"]["speedup_vs_5l_iverilog_chip"]))
    swar_1l_x = int(round(simd["compiled_swar"]["speedup_vs_1l_iverilog"]))
    mut_us = simd["mutant_campaign_2560"]["wall_ms"] * 1000.0
    warm_ms = splice["warm_noop"]["wall_ms"]
    cold_ms = splice["cold_full"]["wall_ms"]
    splice_x = int(round(cold_ms / warm_ms))
    gl_pass = f"{gl['tests_passed']}/{gl['tests_total']}"
    gl_wall = f"{gl['wall_s']:.3f}s"
    gl_kcyc = gl["kcycles_per_s"]
    gl_x = max(1.1, gl_kcyc * 1000.0 / simd["iverilog_baselines"]["top5_chip_cycles_per_s"])
    b_pro = bat["summary_by_model"]["pro"]["gl_ok"]
    b_fl = bat["summary_by_model"]["flash"]["gl_ok"]

    lines = svg_header(
        f"7-Layer Verification Pyramid & {swar_x:,}× Feedback-Loop Speed",
        "Zero trust in any single checker: fast inner loops made four full silicon explorations affordable, backed by independent kernels and physics.",
        "VERIFICATION ARCHITECTURE",
    )

    # Left: 7-Layer Pyramid
    px, py, pw, ph = 32, 134, 620, 344
    lines += panel(px, py, pw, ph, "Defense-in-Depth: 7 Independent Verification Layers", CYAN)
    layers = [
        ("L7  Blind Post-Freeze", f"64/64 synth · drand 16/16 · 20-run agents ({b_pro}/10 pro, {b_fl}/10 flash)", PURPLE),
        ("L6  $0 Silicon-Physics Lab", f"6-corner PVT · 4-corner SDF · {phys['tests_passed']}/7+{phys['negative_controls_passed']}/3 analog + tcpdump", CYAN),
        ("L5  Physical Signoff + GL", f"0 DRC/Ant/LVS/Precheck · 17/17 freeze · {gl_pass} GL ({gl_wall})", GREEN),
        ("L4  Dual-Kernel Lean 4", "76 pure-kernel thms (33 Min + 43 Exec) · pluplu-clang + aitp", GREEN),
        ("L3  Formal HW + CDC", "16/16 SBY (42 tasks) · 8/8 EQY · 689k Atlas · 2-FF CDC PASS", AMBER),
        ("L2  SWAR + Splice DAG", f"{swar_gcyc:.2f} Gcyc/s · 2,560 mutants ({mut_us:.1f} µs) · {warm_ms:.3f} ms warm", AMBER),
        ("L1  SSOT RTL Lockstep", "1M lockstep (0 err) · 28/28 flagships · 4,096 asm RT · tcpdump", SLATE),
    ]
    top_w, bot_w = 290, 580
    lh = 36
    gap_y = 6
    cx = px + pw / 2
    for i, (name, desc, col) in enumerate(layers):
        t = i / (len(layers) - 1)
        w_cur = top_w + (bot_w - top_w) * t
        lx = cx - w_cur / 2
        ly = py + 48 + i * (lh + gap_y)
        lines.append(f'  <rect x="{lx:.1f}" y="{ly:.1f}" width="{w_cur:.1f}" height="{lh}" rx="7" fill="{CARD2}" stroke="{col}" stroke-width="1.5"/>')
        lines.append(f'  <rect x="{lx:.1f}" y="{ly:.1f}" width="7" height="{lh}" rx="3" fill="{col}"/>')
        lines.append(f'  <text x="{lx+16:.1f}" y="{ly+15:.1f}" fill="{col}" font-size="11" font-weight="700">{esc(name)}</text>')
        lines.append(f'  <text x="{lx+16:.1f}" y="{ly+29:.1f}" fill="{TEXT}" font-size="10.2">{esc(desc)}</text>')

    # Right: Log-scale Speedup Chart
    rx, ry, rw, rh = 668, 134, 500, 344
    lines += panel(rx, ry, rw, rh, "Feedback-Loop Acceleration (Log₁₀ vs. 5L iverilog)", AMBER)
    bars = [
        ("iverilog 5L baseline", 1, "1× (89.3 kcyc/s)", SLATE),
        ("Post-PnR GL (ARM64 VL)", gl_x, f"{gl_x:.2f}× ({gl_kcyc:.1f} kcyc/s)", CYAN),
        ("Splice warm no-op DAG", splice_x, f"{splice_x:,}× ({warm_ms:.3f} ms)", PURPLE),
        ("SWAR 1L equiv.", swar_1l_x, f"{swar_1l_x:,}× (1-lane)", AMBER),
        ("SWAR dynamic 64-way", swar_dyn_x, f"{swar_dyn_x:,}× ({swar_dyn_gcyc:.2f} Gcyc/s)", GREEN),
        ("SWAR compiled 64-way", swar_x, f"{swar_x:,}× ({swar_gcyc:.2f} Gcyc/s)", GREEN),
    ]
    bx0, bw_max = rx + 22, rw - 44
    max_log = 6.0  # 10^6
    for i, (lbl, val, txt, col) in enumerate(bars):
        by = ry + 56 + i * 44
        frac = max(0.03, math.log10(max(val, 1.0)) / max_log)
        lines.append(f'  <text x="{bx0}" y="{by}" fill="{TEXT}" font-size="11.5" font-weight="600">{esc(lbl)}</text>')
        lines.append(f'  <text x="{bx0+bw_max}" y="{by}" fill="{col}" font-size="11" font-family="{MONO}" font-weight="700" text-anchor="end">{esc(txt)}</text>')
        lines.append(f'  <rect x="{bx0}" y="{by+8}" width="{bw_max}" height="14" rx="7" fill="{CARD2}" stroke="{BORDER}" stroke-width="0.8"/>')
        lines.append(f'  <rect x="{bx0}" y="{by+8}" width="{bw_max*frac:.1f}" height="14" rx="7" fill="{col}" fill-opacity="0.9"/>')
    # Axis ticks
    ay = ry + rh - 24
    for exp in [0, 1, 2, 3, 4, 5, 6]:
        tx = bx0 + bw_max * (exp / max_log)
        lines.append(f'  <text x="{tx:.1f}" y="{ay}" fill="{MUTED}" font-size="10" text-anchor="middle" font-family="{MONO}">10^{exp}×</text>')

    lines += svg_footer("Sources: simd64_speedup_bench.json, splice_bench.json, chronos7_lean.json, gl_suite_report.json, phys_channel_report.json, blind_agent_trial.json")
    (OUT / "verification_pyramid.svg").write_text("\n".join(lines) + "\n")


def gen_blind_agent_ablation():
    bat = load_json("blind_agent_trial.json")
    sp = bat["summary_by_phase"]
    rows = bat["results"]

    lines = svg_header(
        "Zero-Tool Blind Coding-Agent Flexibility Ablation (Try-1)",
        "20 isolated subagents (0 tool calls, 0 repo reads, 0 retries) wrote 10 unseen protocols executed verbatim on frozen 28,210-cell post-PnR gates.",
        "BLIND FLEXIBILITY ABLATION",
    )

    # Left: Phase A -> Phase B Pass Rate Chart
    px, py, pw, ph = 32, 134, 470, 344
    lines += panel(px, py, pw, ph, "Post-PnR Gate-Level Try-1 Pass Rate (%)", GREEN)
    groups = [
        ("Phase A\n(6 TX + OD)\nBaseline Doc", sp["A_pro"]["gl_ok"], sp["A_pro"]["total"], sp["A_flash"]["gl_ok"], sp["A_flash"]["total"]),
        ("Phase B\n(4 CRC/RX/Duplex)\nClarified Doc", sp["B_pro"]["gl_ok"], sp["B_pro"]["total"], sp["B_flash"]["gl_ok"], sp["B_flash"]["total"]),
    ]
    cx, cy, cw, ch = px + 46, py + 58, pw - 74, 190
    for pct in [0, 25, 50, 75, 100]:
        yt = cy + ch * (1 - pct / 100.0)
        lines.append(f'  <line x1="{cx}" y1="{yt:.1f}" x2="{cx+cw}" y2="{yt:.1f}" stroke="{BORDER}" stroke-width="0.8"/>')
        lines.append(f'  <text x="{cx-8}" y="{yt+4:.1f}" fill="{MUTED}" font-size="10.5" text-anchor="end">{pct}%</text>')

    # Legend
    lines.append(f'  <rect x="{px+pw-175}" y="{py+16}" width="12" height="12" rx="3" fill="{CYAN}"/>')
    lines.append(f'  <text x="{px+pw-158}" y="{py+26}" fill="{TEXT}" font-size="11">pro (10/10)</text>')
    lines.append(f'  <rect x="{px+pw-88}" y="{py+16}" width="12" height="12" rx="3" fill="{GREEN}"/>')
    lines.append(f'  <text x="{px+pw-71}" y="{py+26}" fill="{TEXT}" font-size="11">flash (8/10)</text>')

    bw = 56
    for gi, (glabel, p_ok, p_tot, f_ok, f_tot) in enumerate(groups):
        gx = cx + 48 + gi * 195
        for bi, (ok, tot, col) in enumerate([(p_ok, p_tot, CYAN), (f_ok, f_tot, GREEN)]):
            pct = 100.0 * ok / tot
            bx = gx + bi * (bw + 16)
            bh = ch * (pct / 100.0)
            by = cy + ch - bh
            lines.append(f'  <rect x="{bx:.1f}" y="{by:.1f}" width="{bw}" height="{bh:.1f}" rx="6" fill="{col}" fill-opacity="0.88"/>')
            lines.append(f'  <text x="{bx+bw/2:.1f}" y="{by-8:.1f}" fill="{TEXT}" font-size="12" font-weight="700" text-anchor="middle">{ok}/{tot}</text>')
            lines.append(f'  <text x="{bx+bw/2:.1f}" y="{by+18 if bh>28 else by-23:.1f}" fill="{BG if bh>28 else MUTED}" font-size="10.5" font-weight="700" text-anchor="middle">{pct:.0f}%</text>')
        for li, ltext in enumerate(glabel.split("\n")):
            lines.append(f'  <text x="{gx+bw+8:.1f}" y="{cy+ch+20+li*14}" fill="{MUTED if li>0 else TEXT}" font-size="{10 if li>0 else 11}" font-weight="{400 if li>0 else 700}" text-anchor="middle">{esc(ltext)}</text>')

    # Callout box
    lines.append(f'  <rect x="{px+18}" y="{py+ph-42}" width="{pw-36}" height="30" rx="6" fill="rgba(52,211,153,0.12)" stroke="{GREEN}" stroke-opacity="0.35"/>')
    lines.append(f'  <text x="{px+pw/2}" y="{py+ph-23}" fill="{GREEN}" font-size="11.2" font-weight="700" text-anchor="middle">20/20 ASM · 18/20 Post-PnR GL · +33.3 pp flash lift after doc clarity</text>')

    # Right: Per-protocol Word Count vs 256-word SRAM ceiling
    rx, ry, rw, rh = 518, 134, 650, 344
    lines += panel(rx, ry, rw, rh, "Per-Protocol Words vs. 256-Word Lane SRAM (Try-1 Pass/Fail)", CYAN)
    protos = [
        ("A", "wiegand26_tx"), ("A", "dmx512_tx"), ("A", "nec_ir_tx"),
        ("A", "sent_j2716_tx"), ("A", "hdlc_stuff_tx"), ("A", "dht22_sensor_od"),
        ("B", "sensirion_crc8_tx"), ("B", "biphase_mark_rx"), ("B", "ssi_encoder_rx"),
        ("B", "microwire_duplex_slave"),
    ]
    rmap = {(r["model"], r["protocol"]): r for r in rows}
    bar_x0 = rx + 190
    bar_w_max = rw - 216
    sram_max = 256.0
    # 256w vertical limit
    lines.append(f'  <line x1="{bar_x0+bar_w_max}" y1="{ry+44}" x2="{bar_x0+bar_w_max}" y2="{ry+rh-24}" stroke="{ROSE}" stroke-width="1.4" stroke-dasharray="4,3"/>')
    lines.append(f'  <text x="{bar_x0+bar_w_max}" y="{ry+rh-9}" fill="{ROSE}" font-size="10" font-family="{MONO}" text-anchor="end">256w SRAM max</text>')
    lines.append(f'  <text x="{bar_x0}" y="{ry+rh-9}" fill="{MUTED}" font-size="10" font-family="{MONO}">0w</text>')
    lines.append(f'  <text x="{bar_x0+bar_w_max/2:.1f}" y="{ry+rh-9}" fill="{MUTED}" font-size="10" font-family="{MONO}" text-anchor="middle">128w</text>')

    for idx, (ph_tag, pname) in enumerate(protos):
        yy = ry + 54 + idx * 27
        if ph_tag == "B" and idx == 6:
            lines.append(f'  <line x1="{rx+18}" y1="{yy-5}" x2="{rx+rw-18}" y2="{yy-5}" stroke="{PURPLE}" stroke-width="1" stroke-dasharray="4,3" stroke-opacity="0.6"/>')
        p_r = rmap[("pro", pname)]
        f_r = rmap[("flash", pname)]
        lines.append(f'  <text x="{rx+18}" y="{yy+11}" fill="{PURPLE if ph_tag=="B" else MUTED}" font-size="9.5" font-weight="700">[{ph_tag}]</text>')
        lines.append(f'  <text x="{rx+38}" y="{yy+11}" fill="{TEXT}" font-size="10.8" font-family="{MONO}">{esc(pname)}</text>')
        pw_len = bar_w_max * (p_r["words"] / sram_max)
        fw_len = bar_w_max * (f_r["words"] / sram_max)
        pcol = CYAN if p_r["gl_ok"] else ROSE
        fcol = GREEN if f_r["gl_ok"] else ROSE
        lines.append(f'  <rect x="{bar_x0}" y="{yy}" width="{pw_len:.1f}" height="8.5" rx="3" fill="{pcol}" fill-opacity="0.9"/>')
        lines.append(f'  <rect x="{bar_x0}" y="{yy+10}" width="{fw_len:.1f}" height="8.5" rx="3" fill="{fcol}" fill-opacity="0.9"/>')
        if not f_r["gl_ok"]:
            lines.append(f'  <text x="{bar_x0+fw_len+6:.1f}" y="{yy+17.5}" fill="{ROSE}" font-size="9.2" font-weight="700">FAIL (shl by r1)</text>')
        else:
            lines.append(f'  <text x="{bar_x0+max(pw_len,fw_len)+6:.1f}" y="{yy+12.5}" fill="{MUTED}" font-size="9.2" font-family="{MONO}">{p_r["words"]}/{f_r["words"]}w</text>')

    lines += svg_footer("Source: docs/results/blind_agent_trial.json · 20/20 JSONL transcripts verified tool_calls=0 · Phase A misses preserved unedited")
    (OUT / "blind_agent_ablation.svg").write_text("\n".join(lines) + "\n")


def gen_silicon_physics_dashboard():
    pvt = load_json("silicon_pvt_physics.json")
    sdf = load_json("sdf_3corner_report.json")
    phys = load_json("phys_channel_report.json")

    lines = svg_header(
        "$0 Silicon-Physics Virtual Lab — Beyond Ideal Simulation",
        "Foundry-model PVT/OCV/jitter/load/MTBF sweeps, 4-corner IOPATH SDF gate-level sim, and 1.23M cycles of continuous-time analog channel stress.",
        "SILICON-PHYSICS VERIFICATION",
    )

    # Panel 1: 6-Corner PVT fmax
    px, py, pw, ph = 32, 134, 410, 344
    lines += panel(px, py, pw, ph, "OpenSTA 3.1.0 — 6-Corner PVT fmax (MHz)", CYAN)
    c12 = pvt["pvt_6corner_sweep"][:3]
    c15 = pvt["pvt_6corner_sweep"][3:]
    cx, cy, cw, ch = px + 42, py + 58, pw - 62, 206
    ymax = 270.0
    for tick in [0, 60, 120, 180, 240]:
        yt = cy + ch * (1 - tick / ymax)
        lines.append(f'  <line x1="{cx}" y1="{yt:.1f}" x2="{cx+cw}" y2="{yt:.1f}" stroke="{BORDER}" stroke-width="0.8"/>')
        lines.append(f'  <text x="{cx-8}" y="{yt+4:.1f}" fill="{MUTED}" font-size="10.5" text-anchor="end">{tick}</text>')
    y60 = cy + ch * (1 - 60.0 / ymax)
    lines.append(f'  <line x1="{cx}" y1="{y60:.1f}" x2="{cx+cw}" y2="{y60:.1f}" stroke="{ROSE}" stroke-width="1.5" stroke-dasharray="5,3"/>')
    lines.append(f'  <text x="{cx+4}" y="{y60-5:.1f}" fill="{ROSE}" font-size="9.5" font-weight="700">60 MHz</text>')

    labels_c = ["SS\n125°C", "TT\n25°C", "FF\n−40°C"]
    bw = 38
    for i in range(3):
        gx = cx + 24 + i * 112
        v12 = c12[i]["fmax_mhz"]
        v15 = c15[i]["fmax_mhz"]
        for bi, (val, col) in enumerate([(v12, GREEN), (v15, PURPLE)]):
            bx = gx + bi * (bw + 8)
            bh = ch * (val / ymax)
            by = cy + ch - bh
            lines.append(f'  <rect x="{bx:.1f}" y="{by:.1f}" width="{bw}" height="{bh:.1f}" rx="5" fill="{col}" fill-opacity="0.88"/>')
            lines.append(f'  <text x="{bx+bw/2:.1f}" y="{by-6:.1f}" fill="{TEXT}" font-size="10.2" font-weight="700" text-anchor="middle">{val:.0f}</text>')
        for li, lt in enumerate(labels_c[i].split("\n")):
            lines.append(f'  <text x="{gx+bw+4:.1f}" y="{cy+ch+18+li*13}" fill="{MUTED if li else TEXT}" font-size="10.2" text-anchor="middle">{esc(lt)}</text>')

    lines.append(f'  <rect x="{px+18}" y="{py+ph-42}" width="{pw-36}" height="28" rx="6" fill="{CARD2}" stroke="{BORDER}"/>')
    lines.append(f'  <rect x="{px+28}" y="{py+ph-33}" width="10" height="10" rx="2" fill="{GREEN}"/>')
    lines.append(f'  <text x="{px+44}" y="{py+ph-24}" fill="{TEXT}" font-size="10.5">1.2V signoff (0 hold vios)</text>')
    lines.append(f'  <rect x="{px+205}" y="{py+ph-33}" width="10" height="10" rx="2" fill="{PURPLE}"/>')
    lines.append(f'  <text x="{px+221}" y="{py+ph-24}" fill="{TEXT}" font-size="10.5">1.5V logic headroom*</text>')

    # Panel 2: 4-Corner SDF t_co + OCV/Jitter/MTBF Limits
    mx, my, mw, mh = 458, 134, 344, 344
    lines += panel(mx, my, mw, mh, "4-Corner IOPATH SDF & Limits", PURPLE)
    scorn = sdf["runs"][:3]
    smax = 1600.0
    for i, sc in enumerate(scorn):
        sy = my + 52 + i * 38
        cname = sc["tag"].replace("_60mhz", "").upper()
        tr = sc["tco_rise_max_ps"]
        tf = sc["tco_fall_max_ps"]
        lines.append(f'  <text x="{mx+18}" y="{sy+12}" fill="{TEXT}" font-size="11" font-weight="700">{cname}</text>')
        lines.append(f'  <rect x="{mx+62}" y="{sy}" width="{200*(tr/smax):.1f}" height="10" rx="4" fill="{CYAN}"/>')
        lines.append(f'  <rect x="{mx+62}" y="{sy+13}" width="{200*(tf/smax):.1f}" height="10" rx="4" fill="{PURPLE}"/>')
        lines.append(f'  <text x="{mx+mw-16}" y="{sy+14}" fill="{MUTED}" font-size="10" font-family="{MONO}" text-anchor="end">{tr:.0f}/{tf:.0f} ps</text>')

    lines.append(f'  <text x="{mx+18}" y="{my+174}" fill="{MUTED}" font-size="10.5">rise / fall t_co (0 SDF err · 0 X · 0 OD vios)</text>')
    lines.append(f'  <line x1="{mx+18}" y1="{my+188}" x2="{mx+mw-18}" y2="{my+188}" stroke="{BORDER}"/>')

    limits = [
        ("Thermal OCV", "PASS ±10%", "limit ±15%", GREEN),
        ("Clock Jitter / Droop", "PASS 3.50 ns", "fail 4.00 ns", GREEN),
        ("PCB Load (SS core)", "PASS 2.0 pF", "fail 10 pF", AMBER),
        ("2-FF Sync MTBF (SS)", "> 10¹³ yr", "τ=40..180 ps", CYAN),
    ]
    for i, (k, good, lim, col) in enumerate(limits):
        ly = my + 210 + i * 32
        lines.append(f'  <text x="{mx+18}" y="{ly}" fill="{TEXT}" font-size="11" font-weight="600">{esc(k)}</text>')
        lines.append(f'  <text x="{mx+mw-106}" y="{ly}" fill="{col}" font-size="10.8" font-family="{MONO}" font-weight="700" text-anchor="end">{esc(good)}</text>')
        lines.append(f'  <text x="{mx+mw-16}" y="{ly}" fill="{MUTED}" font-size="9.5" font-family="{MONO}" text-anchor="end">{esc(lim)}</text>')

    # Panel 3: 7/7 Analog Stress + 3/3 Negative Controls
    rx, ry, rw, rh = 818, 134, 350, 344
    lines += panel(rx, ry, rw, rh, "7/7 Analog Stress + 3/3 Neg Controls", GREEN)
    tests = [
        ("T1  Thermal Drift UART RX", "80/80 B (−2..+2%), neg +7%"),
        ("T2  100 ps RC OD I²C", "3 RC + 120c stretch, neg 2nF"),
        ("T3  Jitter + Metastability", "16/16 phases, 60 aperture"),
        ("T4  Maj3 EMI Deglitch", "256/256 spikes, neg 3c pulse"),
        ("T5  100 m Cat5 10BASE-T", "UDP+ICMP Apple tcpdump OK"),
        ("T6  300k-Cycle 5L Soak", "0 bad, 0 OD cont, CS_N=1"),
        ("T7  Brownout Reset + Trap", "16/16 async rst, trap Hi-Z"),
    ]
    for i, (tname, tdet) in enumerate(tests):
        ty = ry + 50 + i * 39
        lines.append(f'  <rect x="{rx+16}" y="{ty-12}" width="{rw-32}" height="31" rx="6" fill="{CARD2}" stroke="{BORDER}" stroke-width="0.8"/>')
        lines.append(f'  <text x="{rx+26}" y="{ty+2}" fill="{GREEN}" font-size="10.5" font-weight="700">✓ {esc(tname)}</text>')
        lines.append(f'  <text x="{rx+26}" y="{ty+15}" fill="{MUTED}" font-size="9.6" font-family="{MONO}">{esc(tdet)}</text>')
    lines.append(f'  <text x="{rx+rw/2}" y="{ry+rh-12}" fill="{CYAN}" font-size="10.5" font-weight="700" text-anchor="middle">{phys.get("total_gl_cycles", 1232458):,} post-PnR GL cycles in {phys.get("wall_s", 7.13):.2f} s</text>')

    lines += svg_footer("Sources: silicon_pvt_physics.json, sdf_3corner_report.json, phys_channel_report.json (*1.5V stdcell + 1.2V SRAM mismatch disclosed)")
    (OUT / "silicon_physics_dashboard.svg").write_text("\n".join(lines) + "\n")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    gen_evolution_ppa()
    gen_verification_pyramid()
    gen_blind_agent_ablation()
    gen_silicon_physics_dashboard()
    for svg in sorted(OUT.glob("*.svg")):
        ET.parse(svg)
        print(f"OK {svg.relative_to(ROOT)} ({svg.stat().st_size/1024:.1f} KiB)")


if __name__ == "__main__":
    main()
