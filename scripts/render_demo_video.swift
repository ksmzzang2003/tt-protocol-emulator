import AVFoundation
import AppKit
import CoreGraphics
import CoreText
import Foundation

struct SceneItem: Codable {
    let index: Int
    let kicker: String
    let title: String
    let subtitle: String
    let audioPath: String
    let duration: Double
}

struct Manifest: Codable {
    let width: Int
    let height: Int
    let fps: Int
    let gdsPath: String
    let outPath: String
    let scenes: [SceneItem]
}

// Palette
func rgba(_ hex: UInt32, _ a: CGFloat = 1.0) -> CGColor {
    let r = CGFloat((hex >> 16) & 0xFF) / 255.0
    let g = CGFloat((hex >> 8) & 0xFF) / 255.0
    let b = CGFloat(hex & 0xFF) / 255.0
    return CGColor(red: r, green: g, blue: b, alpha: a)
}

let cBG     = rgba(0x0B0F17)
let cCard   = rgba(0x131A26)
let cCard2  = rgba(0x0D1420)
let cBorder = rgba(0x273449)
let cText   = rgba(0xE6EDF7)
let cMuted  = rgba(0x8FA3BF)
let cCyan   = rgba(0x38BDF8)
let cGreen  = rgba(0x34D399)
let cAmber  = rgba(0xFBBF24)
let cRose   = rgba(0xFB7185)
let cPurple = rgba(0xA78BFA)
let cSlate  = rgba(0x475569)

// Helpers (top-down coordinate system helper: flip Y using height)
let W: CGFloat = 1920
let H: CGFloat = 1080

func fillRound(_ ctx: CGContext, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, r: CGFloat, fill: CGColor, stroke: CGColor? = nil, lw: CGFloat = 1.5) {
    let rect = CGRect(x: x, y: H - y - h, width: w, height: h)
    let path = CGPath(roundedRect: rect, cornerWidth: r, cornerHeight: r, transform: nil)
    ctx.addPath(path)
    ctx.setFillColor(fill)
    ctx.fillPath()
    if let s = stroke {
        ctx.addPath(path)
        ctx.setStrokeColor(s)
        ctx.setLineWidth(lw)
        ctx.strokePath()
    }
}

func drawLine(_ ctx: CGContext, x1: CGFloat, y1: CGFloat, x2: CGFloat, y2: CGFloat, color: CGColor, lw: CGFloat = 1.5, dash: [CGFloat]? = nil) {
    ctx.saveGState()
    ctx.setStrokeColor(color)
    ctx.setLineWidth(lw)
    if let d = dash { ctx.setLineDash(phase: 0, lengths: d) }
    ctx.move(to: CGPoint(x: x1, y: H - y1))
    ctx.addLine(to: CGPoint(x: x2, y: H - y2))
    ctx.strokePath()
    ctx.restoreGState()
}

func makeFont(size: CGFloat, bold: Bool = false, mono: Bool = false) -> NSFont {
    if mono {
        return NSFont.monospacedSystemFont(ofSize: size, weight: bold ? .bold : .regular)
    }
    return NSFont.systemFont(ofSize: size, weight: bold ? .bold : .medium)
}

func drawText(_ ctx: CGContext, _ s: String, x: CGFloat, y: CGFloat, size: CGFloat, color: CGColor, bold: Bool = false, mono: Bool = false, align: String = "left", maxWidth: CGFloat? = nil) {
    let font = makeFont(size: size, bold: bold, mono: mono)
    let pStyle = NSMutableParagraphStyle()
    if align == "center" { pStyle.alignment = .center }
    else if align == "right" { pStyle.alignment = .right }
    else { pStyle.alignment = .left }
    pStyle.lineBreakMode = .byWordWrapping

    let attrs: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: NSColor(cgColor: color) ?? NSColor.white,
        .paragraphStyle: pStyle
    ]
    let attrStr = NSAttributedString(string: s, attributes: attrs)
    let framesetter = CTFramesetterCreateWithAttributedString(attrStr)
    let mw = maxWidth ?? (W - x - 60)
    let suggested = CTFramesetterSuggestFrameSizeWithConstraints(framesetter, CFRange(location: 0, length: s.utf16.count), nil, CGSize(width: mw, height: 600), nil)
    let boxH = max(suggested.height + 6, size * 1.45)
    var drawX = x
    if align == "center" { drawX = x - mw / 2 }
    else if align == "right" { drawX = x - mw }
    let rect = CGRect(x: drawX, y: H - y - boxH, width: mw, height: boxH)
    let path = CGPath(rect: rect, transform: nil)
    let frame = CTFramesetterCreateFrame(framesetter, CFRange(location: 0, length: s.utf16.count), path, nil)
    CTFrameDraw(frame, ctx)
}

func drawBadge(_ ctx: CGContext, _ text: String, x: CGFloat, y: CGFloat, color: CGColor) -> CGFloat {
    let w = max(120, CGFloat(text.count) * 11.2 + 34)
    fillRound(ctx, x: x, y: y, w: w, h: 34, r: 17, fill: color.copy(alpha: 0.14)!, stroke: color.copy(alpha: 0.55)!, lw: 1.5)
    drawText(ctx, text, x: x + w / 2, y: y + 6, size: 16, color: color, bold: true, align: "center", maxWidth: w)
    return w
}

func drawImageFit(_ ctx: CGContext, img: CGImage, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat) {
    let iw = CGFloat(img.width), ih = CGFloat(img.height)
    let scale = min(w / iw, h / ih)
    let dw = iw * scale, dh = ih * scale
    let ox = x + (w - dw) / 2
    let oy = y + (h - dh) / 2
    ctx.draw(img, in: CGRect(x: ox, y: H - oy - dh, width: dw, height: dh))
}

func drawKPI(_ ctx: CGContext, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, value: String, label: String, color: CGColor, sub: String = "") {
    fillRound(ctx, x: x, y: y, w: w, h: h, r: 16, fill: cCard, stroke: cBorder, lw: 1.5)
    fillRound(ctx, x: x, y: y, w: w, h: 5, r: 2.5, fill: color)
    drawText(ctx, value, x: x + 26, y: y + 24, size: 46, color: color, bold: true, maxWidth: w - 52)
    drawText(ctx, label, x: x + 26, y: y + 84, size: 20, color: cText, bold: true, maxWidth: w - 52)
    if !sub.isEmpty {
        drawText(ctx, sub, x: x + 26, y: y + 114, size: 16, color: cMuted, mono: true, maxWidth: w - 52)
    }
}

func drawSceneFrame(_ ctx: CGContext, scene: SceneItem, totalScenes: Int, gdsImg: CGImage?, localT: Double) {
    let prog = CGFloat(min(1.0, max(0.0, localT / max(0.1, scene.duration))))
    let anim = CGFloat(min(1.0, max(0.0, localT / 0.85)))
    let ease = 1.0 - pow(1.0 - anim, 3.0)

    // Background
    ctx.setFillColor(cBG)
    ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))

    // Subtle top progress bar
    ctx.setFillColor(rgba(0x162032))
    ctx.fill(CGRect(x: 0, y: H - 6, width: W, height: 6))
    let overallProg = (CGFloat(scene.index - 1) + prog) / CGFloat(totalScenes)
    ctx.setFillColor(cCyan)
    ctx.fill(CGRect(x: 0, y: H - 6, width: W * overallProg, height: 6))

    // Header
    _ = drawBadge(ctx, scene.kicker, x: 80, y: 42, color: cCyan)
    drawText(ctx, "CHRONOS-7 · \(scene.index)/\(totalScenes)", x: W - 80, y: 50, size: 17, color: cMuted, bold: true, mono: true, align: "right", maxWidth: 420)
    drawText(ctx, scene.title, x: 80, y: 92, size: 54, color: cText, bold: true, maxWidth: W - 160)
    drawLine(ctx, x1: 80, y1: 166, x2: W - 80, y2: 166, color: cBorder, lw: 1.5)

    // Main content area: y in [190, 910]
    switch scene.index {
    case 1:
        // Hero Die Showcase
        drawText(ctx, "One uniform 32-bit instruction format. Five independent lanes. Zero hard-wired protocol blocks.", x: 80, y: 186, size: 26, color: cMuted, maxWidth: W - 160)
        fillRound(ctx, x: 80, y: 242, w: W - 160, h: 492, r: 20, fill: cCard, stroke: cBorder, lw: 2)
        if let img = gdsImg {
            drawImageFit(ctx, img: img, x: 108, y: 266, w: W - 216, h: 444)
        }
        drawKPI(ctx, x: 80,   y: 758, w: 420, h: 142, value: "28,210", label: "Standard Cells (IHP 130 nm)", color: cCyan, sub: "5× 256×32 foundry SRAM · 1.225 mm²")
        drawKPI(ctx, x: 526,  y: 758, w: 420, h: 142, value: "75.48 MHz", label: "Slow-Corner Post-RCX fmax", color: cGreen, sub: "+15.48 MHz margin above 60 MHz")
        drawKPI(ctx, x: 972,  y: 758, w: 420, h: 142, value: "28 / 28", label: "Zero-Stub Semantic Flagships", color: cPurple, sub: "max 82 / 256 words per lane")
        drawKPI(ctx, x: 1418, y: 758, w: 422, h: 142, value: "0 / 0 / 0", label: "DRC / Antenna / Netgen LVS", color: cAmber, sub: "TT Precheck + Cloud GDS PASS")

    case 2:
        // 4-Generation PPA Bar Chart
        fillRound(ctx, x: 80, y: 196, w: 1040, h: 696, r: 20, fill: cCard, stroke: cBorder, lw: 1.5)
        drawText(ctx, "SLOW-CORNER POST-RCX fmax (1.08 V / 125 °C)", x: 116, y: 224, size: 20, color: cGreen, bold: true)
        let cx: CGFloat = 160, cy: CGFloat = 300, cw: CGFloat = 890, ch: CGFloat = 460
        let ymax: CGFloat = 90
        for tk in [0, 30, 60, 90] {
            let yy = cy + ch * (1 - CGFloat(tk) / ymax)
            drawLine(ctx, x1: cx, y1: yy, x2: cx + cw, y2: yy, color: cBorder, lw: 1)
            drawText(ctx, "\(tk)", x: cx - 16, y: yy - 12, size: 18, color: cMuted, mono: true, align: "right", maxWidth: 60)
        }
        let y60 = cy + ch * (1 - 60.0 / ymax)
        drawLine(ctx, x1: cx, y1: y60, x2: cx + cw, y2: y60, color: cRose, lw: 3, dash: [12, 8])
        let gens: [(String, CGFloat, CGColor)] = [
            ("Chronos-5", 54.57, cSlate),
            ("Chronos-6", 58.47, cAmber),
            ("Chronos-Min", 75.48, cPurple),
            ("Chronos-7", 75.48, cGreen),
        ]
        let bw: CGFloat = 136
        let gap = (cw - bw * 4) / 5
        for (i, g) in gens.enumerated() {
            let bx = cx + gap + CGFloat(i) * (bw + gap)
            let bh = ch * (g.1 / ymax) * ease
            let by = cy + ch - bh
            fillRound(ctx, x: bx, y: by, w: bw, h: max(4, bh), r: 10, fill: g.2)
            drawText(ctx, String(format: "%.2f", g.1), x: bx + bw / 2, y: by - 36, size: 24, color: cText, bold: true, mono: true, align: "center", maxWidth: 160)
            drawText(ctx, g.0, x: bx + bw / 2, y: cy + ch + 18, size: 21, color: i == 3 ? cGreen : cMuted, bold: i == 3, align: "center", maxWidth: 180)
        }
        // Draw dashed line & opaque target pill in clear headroom left of Chronos-Min
        drawLine(ctx, x1: cx, y1: y60, x2: cx + cw, y2: y60, color: cRose.copy(alpha: 0.78)!, lw: 2.2, dash: [10, 8])
        drawLine(ctx, x1: cx + 225, y1: y60 - 48, x2: cx + 225, y2: y60, color: cRose, lw: 1.5)
        fillRound(ctx, x: cx + 10, y: y60 - 80, w: 238, h: 32, r: 8, fill: rgba(0x131A26, 0.96), stroke: cRose, lw: 1.5)
        drawText(ctx, "60 MHz nominal target", x: cx + 129, y: y60 - 74, size: 17, color: cRose, bold: true, align: "center", maxWidth: 226)
        drawText(ctx, "60 MHz closes at worst-case PVT only after switching to 1-format TTA.", x: 116, y: 836, size: 21, color: cMuted, maxWidth: 960)

        // Right KPI column
        drawKPI(ctx, x: 1152, y: 196, w: 688, h: 156, value: "462 lines  (−58.8%)", label: "Lane SystemVerilog RTL", color: cCyan, sub: "Down from 1,121 lines in Chronos-6")
        drawKPI(ctx, x: 1152, y: 376, w: 688, h: 156, value: "28,210 cells  (−22.7%)", label: "Standard Cell Count", color: cPurple, sub: "56.35% core utilization · −8.7% DFFs")
        drawKPI(ctx, x: 1152, y: 556, w: 688, h: 156, value: "1.677 m  (−31.0%)", label: "Total Routed Wirelength", color: cAmber, sub: "201,236 vias vs. 293,306 in Chronos-6")
        drawKPI(ctx, x: 1152, y: 736, w: 688, h: 156, value: "16m 17s  (3.77× faster)", label: "Full 5-Metal Signoff Wall", color: cGreen, sub: "Down from 1h 01m 20s in Chronos-6")

    case 3:
        // 32-bit uniform word format
        fillRound(ctx, x: 80, y: 196, w: W - 160, h: 244, r: 20, fill: cCard, stroke: cBorder, lw: 1.5)
        drawText(ctx, "ONE UNIFORM 32-BIT TRANSPORT-TRIGGERED WORD (PIPE_IR=1 ZERO-BUBBLE PREFETCH)", x: 116, y: 222, size: 19, color: cCyan, bold: true)
        let fields: [(String, String, CGFloat, CGColor)] = [
            ("dst",   "31:28", 180, cCyan),
            ("src",   "27:24", 180, cPurple),
            ("cond",  "23",    90,  cAmber),
            ("cinv",  "22",    90,  cAmber),
            ("side",  "21",    90,  cGreen),
            ("sval",  "20:17", 170, cGreen),
            ("opt",   "16",    90,  cRose),
            ("delay", "15:11", 210, cCyan),
            ("imm11", "10:0",  580, cPurple),
        ]
        var fx: CGFloat = 116
        for f in fields {
            fillRound(ctx, x: fx, y: 274, w: f.2 - 8, h: 98, r: 10, fill: f.3.copy(alpha: 0.16)!, stroke: f.3, lw: 2)
            drawText(ctx, f.0, x: fx + (f.2 - 8) / 2, y: 294, size: 26, color: cText, bold: true, mono: true, align: "center", maxWidth: f.2 - 12)
            drawText(ctx, f.1, x: fx + (f.2 - 8) / 2, y: 334, size: 17, color: f.3, mono: true, align: "center", maxWidth: f.2 - 12)
            fx += f.2
        }
        drawText(ctx, "Lower 16 bits hold delay + imm11 — enabling single-word Meta-Lane DMA instruction synthesis on-chip.", x: 116, y: 392, size: 20, color: cMuted, maxWidth: W - 232)

        // Autonomous Meta-Lane Diagram
        fillRound(ctx, x: 80, y: 468, w: W - 160, h: 422, r: 20, fill: cCard, stroke: cBorder, lw: 1.5)
        drawText(ctx, "ZERO-HOST AUTONOMOUS META-LANE SELF-SYNTHESIS (POST-PnR GL TEST 9 · CS_N = 1 FOREVER)", x: 116, y: 496, size: 19, color: cGreen, bold: true)

        fillRound(ctx, x: 116, y: 564, w: 280, h: 150, r: 14, fill: cCard2, stroke: cAmber, lw: 2.5)
        drawText(ctx, "External Wire", x: 256, y: 604, size: 24, color: cAmber, bold: true, align: "center", maxWidth: 250)
        drawText(ctx, "Unknown timing\nT = 12c -> 20c", x: 256, y: 644, size: 19, color: cMuted, mono: true, align: "center", maxWidth: 250)

        fillRound(ctx, x: 472, y: 564, w: 340, h: 150, r: 14, fill: cCard2, stroke: cCyan, lw: 2.5)
        drawText(ctx, "Lane 0 (Synthesizer)", x: 642, y: 598, size: 24, color: cCyan, bold: true, align: "center", maxWidth: 320)
        drawText(ctx, "meta_self_synth (32w)\nMeasures & emits TTA", x: 642, y: 638, size: 18, color: cMuted, mono: true, align: "center", maxWidth: 320)

        fillRound(ctx, x: 890, y: 564, w: 380, h: 150, r: 14, fill: cCard2, stroke: cPurple, lw: 2.5)
        drawText(ctx, "Meta-Lane DMA (27 FFs)", x: 1080, y: 598, size: 24, color: cPurple, bold: true, align: "center", maxWidth: 360)
        drawText(ctx, "XBAR dst = 5, 6, 7\nHost SPI priority guard", x: 1080, y: 638, size: 18, color: cMuted, mono: true, align: "center", maxWidth: 360)

        fillRound(ctx, x: 1348, y: 564, w: 456, h: 150, r: 14, fill: cCard2, stroke: cGreen, lw: 2.5)
        drawText(ctx, "Lane 1 SRAM (Rewritten)", x: 1576, y: 598, size: 24, color: cGreen, bold: true, align: "center", maxWidth: 420)
        drawText(ctx, "Hot-swapped live on silicon!\nPeer Lanes 2 & 3: 0c jitter", x: 1576, y: 638, size: 18, color: cGreen, mono: true, align: "center", maxWidth: 420)

        for ax in [(CGFloat(396), CGFloat(472)), (812, 890), (1270, 1348)] {
            drawLine(ctx, x1: ax.0, y1: 639, x2: ax.1, y2: 639, color: cGreen, lw: 4)
            drawText(ctx, "▶", x: ax.1 - 14, y: 622, size: 24, color: cGreen, bold: true, maxWidth: 28)
        }
        fillRound(ctx, x: 116, y: 756, w: W - 232, h: 92, r: 12, fill: cCard2, stroke: cGreen.copy(alpha: 0.45)!, lw: 1.5)
        drawText(ctx, "Formal Proof: meta_dma_iso.sby (rIC3 unbounded) + ChronosMin invariants  ·  Silicon Proof: GL Test 9 PASS (cs_high=1, t1=12->20, p2_bad=0, p3_bad=0)", x: 960, y: 786, size: 20, color: cGreen, bold: true, mono: true, align: "center", maxWidth: W - 260)

    case 4:
        // Concurrent 3-Protocol Terminal + Waveform
        fillRound(ctx, x: 80, y: 196, w: W - 160, h: 310, r: 18, fill: cCard2, stroke: cBorder, lw: 1.8)
        fillRound(ctx, x: 80, y: 196, w: W - 160, h: 42, r: 18, fill: rgba(0x162032))
        drawText(ctx, "●  ●  ●    concurrent_3proto_demo — 3 Real Protocols Simultaneously on 3 Lanes", x: 110, y: 206, size: 17, color: cMuted, bold: true, mono: true, maxWidth: 1100)
        drawText(ctx, "$ cargo run --release -p chronos_tta --bin concurrent_3proto_demo", x: 116, y: 266, size: 24, color: cCyan, mono: true, maxWidth: W - 232)
        drawText(ctx, "OK concurrent 3-protocol demo: UART \"C7!\" + SPI MOSI=0xA5/MISO=0x3C", x: 116, y: 318, size: 25, color: cGreen, bold: true, mono: true, maxWidth: W - 232)
        drawText(ctx, "   + I2C addr=0x42 data=0x9B (START/STOP, od_vios=0)", x: 116, y: 356, size: 25, color: cGreen, bold: true, mono: true, maxWidth: W - 232)
        drawText(ctx, "   halt cycles: uart=Some(334)  spi=Some(465)  i2c=Some(764)", x: 116, y: 404, size: 22, color: cText, mono: true, maxWidth: W - 232)
        drawText(ctx, "   all-three-active overlap = 334 cycles  (0 hardware edits — firmware only)", x: 116, y: 442, size: 22, color: cAmber, bold: true, mono: true, maxWidth: W - 232)

        // 3 Waveform Lanes
        fillRound(ctx, x: 80, y: 530, w: W - 160, h: 200, r: 16, fill: cCard, stroke: cBorder, lw: 1.5)
        let waves: [(String, CGColor, [Int])] = [
            ("Lane 0 · UART \"C7!\"", cCyan,   [1,1,0,1,1,0,0,0,0,1,1,0,1,1,1,0,1,0,0,1,1,0,1,0,1,1,1,1]),
            ("Lane 1 · SPI M0 0xA5", cPurple, [0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1]),
            ("Lane 2 · I2C 0x42→9B", cGreen,  [1,1,0,0,1,0,0,0,0,1,0,0,1,0,1,0,0,1,1,0,0,1,0,1,1,0,1,1]),
        ]
        for (wi, wv) in waves.enumerated() {
            let wy = 562 + CGFloat(wi) * 54
            drawText(ctx, wv.0, x: 112, y: wy + 6, size: 19, color: wv.1, bold: true, mono: true, maxWidth: 300)
            let sx: CGFloat = 430, step: CGFloat = 49
            ctx.saveGState()
            ctx.setStrokeColor(wv.1)
            ctx.setLineWidth(3)
            for (k, b) in wv.2.enumerated() {
                let x0 = sx + CGFloat(k) * step
                let yy = wy + (b == 1 ? 4 : 30)
                if k == 0 {
                    ctx.move(to: CGPoint(x: x0, y: H - yy))
                } else {
                    let prevY = wy + (wv.2[k - 1] == 1 ? 4 : 30)
                    ctx.addLine(to: CGPoint(x: x0, y: H - prevY))
                    ctx.addLine(to: CGPoint(x: x0, y: H - yy))
                }
                ctx.addLine(to: CGPoint(x: x0 + step, y: H - yy))
            }
            ctx.strokePath()
            ctx.restoreGState()
        }

        drawKPI(ctx, x: 80,   y: 754, w: 564, h: 142, value: "28 / 28", label: "Zero-Stub Semantic Flagships", color: cGreen, sub: "UART · SPI · I2C · USB · 10BASE-T · CAN · SWD · JTAG")
        drawKPI(ctx, x: 678,  y: 754, w: 564, h: 142, value: "28.2 words avg", label: "Compact Code Density (max 82/256)", color: cCyan, sub: "Over 2/3 of every lane SRAM stays free")
        drawKPI(ctx, x: 1276, y: 754, w: 564, h: 142, value: "Apple tcpdump", label: "10 Mbps Manchester UDP + ICMP", color: cPurple, sub: "FCS 0x19C7F82F & 0xF5919C2F · 0 bad cksum")

    case 5:
        // Phase A -> Phase B Blind Agent Ablation
        fillRound(ctx, x: 80, y: 196, w: 980, h: 696, r: 20, fill: cCard, stroke: cBorder, lw: 1.5)
        drawText(ctx, "ZERO-TOOL TRY-1 POST-PnR GATE-LEVEL PASS RATE (20 AUDITED RUNS)", x: 116, y: 224, size: 19, color: cGreen, bold: true)
        let cx: CGFloat = 170, cy: CGFloat = 304, cw: CGFloat = 800, ch: CGFloat = 408
        for pct in [0, 25, 50, 75, 100] {
            let yy = cy + ch * (1 - CGFloat(pct) / 100.0)
            drawLine(ctx, x1: cx, y1: yy, x2: cx + cw, y2: yy, color: cBorder, lw: 1)
            drawText(ctx, "\(pct)%", x: cx - 16, y: yy - 12, size: 18, color: cMuted, mono: true, align: "right", maxWidth: 64)
        }
        let grps: [(String, CGFloat, String, CGFloat, String)] = [
            ("Phase A (6 TX + OD)\nBaseline ISA Manual", 100, "6/6", 66.7, "4/6"),
            ("Phase B (4 CRC/RX/Duplex)\nClarified ISA Manual", 100, "4/4", 100, "4/4"),
        ]
        for (gi, g) in grps.enumerated() {
            let gx = cx + 80 + CGFloat(gi) * 390
            let bw: CGFloat = 108
            // pro
            let bhP = ch * (g.1 / 100.0) * ease
            fillRound(ctx, x: gx, y: cy + ch - bhP, w: bw, h: max(4, bhP), r: 10, fill: cCyan)
            drawText(ctx, g.2, x: gx + bw / 2, y: cy + ch - bhP - 38, size: 28, color: cText, bold: true, align: "center", maxWidth: 120)
            drawText(ctx, "pro", x: gx + bw / 2, y: cy + ch + 10, size: 18, color: cCyan, bold: true, align: "center", maxWidth: 120)
            // flash
            let fx = gx + bw + 28
            let bhF = ch * (g.3 / 100.0) * ease
            fillRound(ctx, x: fx, y: cy + ch - bhF, w: bw, h: max(4, bhF), r: 10, fill: cGreen)
            drawText(ctx, g.4, x: fx + bw / 2, y: cy + ch - bhF - 38, size: 28, color: cText, bold: true, align: "center", maxWidth: 120)
            drawText(ctx, "flash", x: fx + bw / 2, y: cy + ch + 10, size: 18, color: cGreen, bold: true, align: "center", maxWidth: 120)
            drawText(ctx, g.0, x: gx + bw + 14, y: cy + ch + 42, size: 20, color: cText, bold: true, align: "center", maxWidth: 330)
        }
        fillRound(ctx, x: 116, y: 830, w: 908, h: 42, r: 8, fill: cGreen.copy(alpha: 0.14)!, stroke: cGreen.copy(alpha: 0.4)!, lw: 1)
        drawText(ctx, "Phase B flash lift: 66.7% -> 100%  ·  Both Phase-A misses = 1-bit shl assumption  ·  0 tool calls", x: 570, y: 838, size: 18, color: cGreen, bold: true, align: "center", maxWidth: 880)

        drawKPI(ctx, x: 1096, y: 196, w: 744, h: 156, value: "64 / 64", label: "Blind Unknown-Protocol Synthesis", color: cCyan, sub: "32 clean + 32 ±1c jittered · 0.249 s")
        drawKPI(ctx, x: 1096, y: 376, w: 744, h: 156, value: "16 / 16", label: "Live drand Post-Freeze Challenge", color: cPurple, sub: "Round #6778070 (2027-01-01T03:12:00Z)")
        drawKPI(ctx, x: 1096, y: 556, w: 744, h: 156, value: "10 / 10 pro", label: "Zero-Tool Try-1 on Post-PnR Gates", color: cGreen, sub: "Wiegand · DMX · NEC · SENT · HDLC · DHT22 · CRC8 · BMC · SSI · MW")
        drawKPI(ctx, x: 1096, y: 736, w: 744, h: 156, value: "18–38 words", label: "Phase-B flash Compactness", color: cAmber, sub: "Beat pro on 3 of 4 unseen CRC/RX protocols")

    case 6:
        // Verification Speedup Log Bars + Formal Cards
        fillRound(ctx, x: 80, y: 196, w: 1000, h: 696, r: 20, fill: cCard, stroke: cBorder, lw: 1.5)
        drawText(ctx, "FEEDBACK-LOOP SPEEDUP (LOG₁₀ SCALE VS. 5-LANE iverilog)", x: 116, y: 224, size: 19, color: cAmber, bold: true)
        let sbars: [(String, Double, String, CGColor)] = [
            ("iverilog 5L baseline", 1,      "1× (89.3 kcyc/s)", cSlate),
            ("Post-PnR GL (ARM64 VL)", 1.05, "94.2 kcyc/s (0.473 s)", cCyan),
            ("Splice warm no-op DAG", 4246,  "4,246× (0.576 ms)", cPurple),
            ("SWAR 1L equivalent", 24798,    "24,798× (1-lane)", cAmber),
            ("SWAR dynamic 64-way", 165192,  "165,192× (14.75 Gcyc/s)", cGreen),
            ("SWAR compiled 64-way", 228237, "228,237× (20.38 Gcyc/s)", cGreen),
        ]
        for (i, sb) in sbars.enumerated() {
            let yy = 286 + CGFloat(i) * 90
            let frac = CGFloat(max(0.03, log10(max(sb.1, 1.0)) / 6.0)) * ease
            drawText(ctx, sb.0, x: 116, y: yy, size: 22, color: cText, bold: true, maxWidth: 460)
            drawText(ctx, sb.2, x: 1044, y: yy, size: 21, color: sb.3, bold: true, mono: true, align: "right", maxWidth: 480)
            fillRound(ctx, x: 116, y: yy + 36, w: 928, h: 28, r: 14, fill: cCard2, stroke: cBorder, lw: 1)
            fillRound(ctx, x: 116, y: yy + 36, w: max(18, 928 * frac), h: 28, r: 14, fill: sb.3)
        }
        drawText(ctx, "10⁰×                                10²×                                10⁴×                                10⁶×", x: 116, y: 842, size: 17, color: cMuted, mono: true, maxWidth: 940)

        drawKPI(ctx, x: 1112, y: 196, w: 728, h: 156, value: "2,560 / 2,560", label: "SWAR Mutants Killed in 36.6 µs", color: cGreen, sub: "640,000 cross-check cycles · 0 mismatches")
        drawKPI(ctx, x: 1112, y: 376, w: 728, h: 156, value: "76 Theorems", label: "Pure-Kernel Dual-Kernel Lean 4", color: cCyan, sub: "33 ChronosMin + 43 ChronosExec (pluplu + aitp)")
        drawKPI(ctx, x: 1112, y: 556, w: 728, h: 156, value: "16 / 16 SBY", label: "42/42 Formal Tasks + 8/8 EQY", color: cPurple, sub: "tta_isa_miter · meta_dma_iso · chip_top_formal")
        drawKPI(ctx, x: 1112, y: 736, w: 728, h: 156, value: "689,152 Checks", label: "Exhaustive 4-State Mealy Atlas", color: cAmber, sub: "0 errors · CDC PASS (2-FF all 16 pads)")

    case 7:
        // $0 Silicon-Physics Virtual Lab
        fillRound(ctx, x: 80, y: 196, w: 820, h: 696, r: 20, fill: cCard, stroke: cBorder, lw: 1.5)
        drawText(ctx, "OPENSTA 3.1.0 — 6-CORNER PVT fmax (MHz)", x: 116, y: 224, size: 19, color: cCyan, bold: true)
        let cx: CGFloat = 156, cy: CGFloat = 300, cw: CGFloat = 680, ch: CGFloat = 430
        let ymax: CGFloat = 270
        for tk in [0, 60, 120, 180, 240] {
            let yy = cy + ch * (1 - CGFloat(tk) / ymax)
            drawLine(ctx, x1: cx, y1: yy, x2: cx + cw, y2: yy, color: cBorder, lw: 1)
            drawText(ctx, "\(tk)", x: cx - 14, y: yy - 11, size: 18, color: cMuted, mono: true, align: "right", maxWidth: 60)
        }
        let y60 = cy + ch * (1 - 60.0 / ymax)
        drawLine(ctx, x1: cx, y1: y60, x2: cx + cw, y2: y60, color: cRose, lw: 2.5, dash: [10, 6])
        let pvtData: [(String, CGFloat, CGFloat)] = [
            ("SS · 125°C", 75.48, 117.35),
            ("TT · 25°C",  119.96, 178.98),
            ("FF · −40°C", 181.42, 248.55),
        ]
        for (i, d) in pvtData.enumerated() {
            let gx = cx + 52 + CGFloat(i) * 214
            let bw: CGFloat = 66
            let h1 = ch * (d.1 / ymax) * ease
            let h2 = ch * (d.2 / ymax) * ease
            fillRound(ctx, x: gx, y: cy + ch - h1, w: bw, h: max(4, h1), r: 8, fill: cGreen)
            fillRound(ctx, x: gx + bw + 14, y: cy + ch - h2, w: bw, h: max(4, h2), r: 8, fill: cPurple)
            drawText(ctx, String(format: "%.0f", d.1), x: gx + bw / 2, y: cy + ch - h1 - 32, size: 20, color: cText, bold: true, align: "center", maxWidth: 90)
            drawText(ctx, String(format: "%.0f", d.2), x: gx + bw + 14 + bw / 2, y: cy + ch - h2 - 32, size: 20, color: cText, bold: true, align: "center", maxWidth: 90)
            drawText(ctx, d.0, x: gx + bw + 7, y: cy + ch + 16, size: 19, color: cText, bold: true, align: "center", maxWidth: 160)
        }
        drawText(ctx, "■ 1.2 V exact signoff (0 hold vios)     ■ 1.5 V stdcell logic headroom*", x: 116, y: 816, size: 18, color: cMuted, maxWidth: 740)
        drawText(ctx, "*1.5 V stdcell + 1.2 V SRAM mismatch disclosed in docs/silicon_physics_verification.md", x: 116, y: 848, size: 15, color: cMuted, mono: true, maxWidth: 740)

        fillRound(ctx, x: 930, y: 196, w: 910, h: 696, r: 20, fill: cCard, stroke: cBorder, lw: 1.5)
        drawText(ctx, "4-CORNER SDF + 7/7 ANALOG STRESS (+ 3/3 NEG CONTROLS)", x: 966, y: 224, size: 19, color: cGreen, bold: true)
        let checks: [(String, String, CGColor)] = [
            ("4-Corner IOPATH SDF",   "t_co: 1,430 > 890 > 580 ps · 0 SDF err · 0 X", cPurple),
            ("OCV & Jitter Limits",   "PASS ±10% OCV · PASS 3.50 ns jitter", cCyan),
            ("2-FF Sync MTBF (SS)",   "t_res = 10.79 ns · log10(MTBF_yr) = 13..104", cCyan),
            ("T1  UART Thermal Drift","80/80 B (−2..+2%) · neg +7% caught (4 err)", cGreen),
            ("T2  100 ps RC OD I2C",  "3 RC corners + 120c stretch · neg 2nF caught", cGreen),
            ("T3  Jitter + Metastab", "16/16 phases · 60 aperture events · 0 bad", cGreen),
            ("T4  Maj3 EMI Deglitch", "256/256 spikes rejected · neg 3c pulse", cGreen),
            ("T5  100 m Cat5 Eth",    "UDP + ICMP decoded by Apple tcpdump", cGreen),
            ("T6  300k-Cycle Soak",   "5 lanes concurrent · 0 err · 0 OD contention", cGreen),
            ("T7  Brownout + Trap",   "16/16 async resets · trap(0xE2) Hi-Z", cGreen),
        ]
        for (i, ch) in checks.enumerated() {
            let cy2 = 278 + CGFloat(i) * 58
            fillRound(ctx, x: 964, y: cy2, w: 842, h: 48, r: 9, fill: cCard2, stroke: cBorder, lw: 1)
            drawText(ctx, "✓  " + ch.0, x: 984, y: cy2 + 12, size: 19, color: ch.2, bold: true, maxWidth: 320)
            drawText(ctx, ch.1, x: 1788, y: cy2 + 13, size: 16.5, color: cText, mono: true, align: "right", maxWidth: 500)
        }

    default:
        // Scene 8: Frozen Silicon, CI & Live Playground
        fillRound(ctx, x: 80, y: 196, w: 860, h: 356, r: 18, fill: cCard2, stroke: cGreen.copy(alpha: 0.6)!, lw: 2)
        drawText(ctx, "$ ./scripts/check_hardware_freeze.sh", x: 118, y: 234, size: 25, color: cCyan, mono: true, maxWidth: 790)
        drawText(ctx, "OK [hw-freeze] 17/17 frozen silicon files", x: 118, y: 288, size: 27, color: cGreen, bold: true, mono: true, maxWidth: 790)
        drawText(ctx, "   match Chronos-7 SHA-256", x: 118, y: 326, size: 27, color: cGreen, bold: true, mono: true, maxWidth: 790)
        drawText(ctx, "✓  Cloud CI: gds (650c82b) · test · docs · site", x: 118, y: 394, size: 23, color: cText, bold: true, maxWidth: 790)
        drawText(ctx, "✓  Local: 0 DRC · 0 Ant · 0 LVS · TT Precheck PASS", x: 118, y: 438, size: 23, color: cText, bold: true, maxWidth: 790)
        drawText(ctx, "✓  16/16 verify_fast.sh gates GREEN (~8.6 s warm)", x: 118, y: 482, size: 23, color: cAmber, bold: true, maxWidth: 790)

        fillRound(ctx, x: 974, y: 196, w: 866, h: 356, r: 18, fill: cCard, stroke: cBorder, lw: 2)
        if let img = gdsImg {
            drawImageFit(ctx, img: img, x: 998, y: 220, w: 818, h: 308)
        }

        fillRound(ctx, x: 80, y: 584, w: W - 160, h: 306, r: 20, fill: cCard, stroke: cCyan.copy(alpha: 0.45)!, lw: 2)
        drawText(ctx, "Chronos-7 — One format. Any protocol.", x: 960, y: 622, size: 52, color: cText, bold: true, align: "center", maxWidth: W - 220)
        drawText(ctx, "The minimalism is the flexibility.", x: 960, y: 690, size: 30, color: cCyan, bold: true, align: "center", maxWidth: W - 220)
        drawText(ctx, "GitHub:      github.com/ksmzzang2003/tt-protocol-emulator  (branch: chronos-7)", x: 960, y: 760, size: 22, color: cText, mono: true, align: "center", maxWidth: W - 220)
        drawText(ctx, "Playground:  ksmzzang2003.github.io/tt-protocol-emulator/playground/  (38 WASM programs)", x: 960, y: 798, size: 22, color: cGreen, mono: true, align: "center", maxWidth: W - 220)
        drawText(ctx, "3D GDS Die:  ksmzzang2003.github.io/tt-protocol-emulator/", x: 960, y: 836, size: 22, color: cPurple, mono: true, align: "center", maxWidth: W - 220)
    }

    // Bottom Subtitle Bar
    fillRound(ctx, x: 64, y: 928, w: W - 128, h: 122, r: 16, fill: rgba(0x070B12, 0.94), stroke: cBorder, lw: 1.5)
    drawText(ctx, scene.subtitle, x: 960, y: 948, size: 24, color: cText, bold: false, align: "center", maxWidth: W - 200)
}

func renderSceneImage(scene: SceneItem, totalScenes: Int, gdsImg: CGImage?, localT: Double) -> CGImage {
    let cs = CGColorSpaceCreateDeviceRGB()
    let ctx = CGContext(data: nil, width: Int(W), height: Int(H), bitsPerComponent: 8, bytesPerRow: Int(W) * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
    drawSceneFrame(ctx, scene: scene, totalScenes: totalScenes, gdsImg: gdsImg, localT: localT)
    return ctx.makeImage()!
}

func copyImageToPixelBuffer(_ img: CGImage, pool: CVPixelBufferPool) -> CVPixelBuffer {
    var pb: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, pool, &pb)
    let buf = pb!
    CVPixelBufferLockBaseAddress(buf, [])
    let base = CVPixelBufferGetBaseAddress(buf)!
    let bpr = CVPixelBufferGetBytesPerRow(buf)
    let cs = CGColorSpaceCreateDeviceRGB()
    let ctx = CGContext(data: base, width: Int(W), height: Int(H), bitsPerComponent: 8, bytesPerRow: bpr, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
    ctx.draw(img, in: CGRect(x: 0, y: 0, width: W, height: H))
    CVPixelBufferUnlockBaseAddress(buf, [])
    return buf
}

func compositeBlend(a: CGImage, b: CGImage, alpha: CGFloat, pool: CVPixelBufferPool) -> CVPixelBuffer {
    var pb: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, pool, &pb)
    let buf = pb!
    CVPixelBufferLockBaseAddress(buf, [])
    let base = CVPixelBufferGetBaseAddress(buf)!
    let bpr = CVPixelBufferGetBytesPerRow(buf)
    let cs = CGColorSpaceCreateDeviceRGB()
    let ctx = CGContext(data: base, width: Int(W), height: Int(H), bitsPerComponent: 8, bytesPerRow: bpr, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
    ctx.setAlpha(1.0)
    ctx.draw(a, in: CGRect(x: 0, y: 0, width: W, height: H))
    ctx.setAlpha(alpha)
    ctx.draw(b, in: CGRect(x: 0, y: 0, width: W, height: H))
    ctx.setAlpha(1.0)
    CVPixelBufferUnlockBaseAddress(buf, [])
    return buf
}

func main() throws {
    guard CommandLine.arguments.count >= 2 else {
        fputs("usage: render_demo_video <manifest.json>\n", stderr)
        exit(2)
    }
    let mUrl = URL(fileURLWithPath: CommandLine.arguments[1])
    let m = try JSONDecoder().decode(Manifest.self, from: Data(contentsOf: mUrl))
    let outUrl = URL(fileURLWithPath: m.outPath)
    let videoTmp = outUrl.deletingLastPathComponent().appendingPathComponent(".chronos7_video_only.mp4")
    try? FileManager.default.removeItem(at: videoTmp)
    try? FileManager.default.removeItem(at: outUrl)

    var gdsImg: CGImage? = nil
    if let ns = NSImage(contentsOfFile: m.gdsPath) {
        var rect = CGRect(x: 0, y: 0, width: ns.size.width, height: ns.size.height)
        gdsImg = ns.cgImage(forProposedRect: &rect, context: nil, hints: nil)
    }

    // 1. Write H.264 video-only MP4
    let writer = try AVAssetWriter(outputURL: videoTmp, fileType: .mp4)
    let vSettings: [String: Any] = [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: m.width,
        AVVideoHeightKey: m.height,
        AVVideoCompressionPropertiesKey: [
            AVVideoAverageBitRateKey: 320_000,
            AVVideoMaxKeyFrameIntervalKey: m.fps * 5,
            AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
        ]
    ]
    let vInput = AVAssetWriterInput(mediaType: .video, outputSettings: vSettings)
    vInput.expectsMediaDataInRealTime = false
    let pbAttrs: [String: Any] = [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferWidthKey as String: m.width,
        kCVPixelBufferHeightKey as String: m.height,
    ]
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: vInput, sourcePixelBufferAttributes: pbAttrs)
    writer.add(vInput)
    writer.startWriting()
    writer.startSession(atSourceTime: .zero)

    let fps = m.fps
    let fadeFrames = Int(Double(fps) * 0.45)
    var globalFrame = 0
    var prevFinalImg: CGImage? = nil

    for s in m.scenes {
        let sFrames = Int(round(s.duration * Double(fps)))
        let staticImg = renderSceneImage(scene: s, totalScenes: m.scenes.count, gdsImg: gdsImg, localT: s.duration)
        let animFrames = min(sFrames, Int(Double(fps) * 0.90))
        print("Rendering scene \(s.index)/\(m.scenes.count): \(sFrames) frames (\(String(format: "%.2f", s.duration))s)")
        for f in 0..<sFrames {
            autoreleasepool {
                while !vInput.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.002) }
                let localT = Double(f) / Double(fps)
                let curImg = (f < animFrames)
                    ? renderSceneImage(scene: s, totalScenes: m.scenes.count, gdsImg: gdsImg, localT: localT)
                    : staticImg
                let pb: CVPixelBuffer
                if let pImg = prevFinalImg, f < fadeFrames {
                    let a = CGFloat(f + 1) / CGFloat(fadeFrames)
                    pb = compositeBlend(a: pImg, b: curImg, alpha: a, pool: adaptor.pixelBufferPool!)
                } else {
                    pb = copyImageToPixelBuffer(curImg, pool: adaptor.pixelBufferPool!)
                }
                let pts = CMTime(value: Int64(globalFrame), timescale: CMTimeScale(fps))
                adaptor.append(pb, withPresentationTime: pts)
                globalFrame += 1
            }
        }
        prevFinalImg = staticImg
    }

    vInput.markAsFinished()
    let sem = DispatchSemaphore(value: 0)
    writer.finishWriting { sem.signal() }
    sem.wait()
    if writer.status != .completed {
        fputs("Video writer failed: \(String(describing: writer.error))\n", stderr)
        exit(1)
    }

    // 2. Mux video + sequential scene audio tracks into final MP4 (AAC)
    let comp = AVMutableComposition()
    let vAsset = AVURLAsset(url: videoTmp)
    let vTrack = vAsset.tracks(withMediaType: .video).first!
    let cV = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
    try cV.insertTimeRange(CMTimeRange(start: .zero, duration: vAsset.duration), of: vTrack, at: .zero)

    let cA = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
    var cursor = CMTime.zero
    for s in m.scenes {
        let aAsset = AVURLAsset(url: URL(fileURLWithPath: s.audioPath))
        if let aTrack = aAsset.tracks(withMediaType: .audio).first {
            let dur = min(aAsset.duration, CMTime(seconds: s.duration, preferredTimescale: 48000))
            try cA.insertTimeRange(CMTimeRange(start: .zero, duration: dur), of: aTrack, at: cursor)
        }
        cursor = cursor + CMTime(seconds: s.duration, preferredTimescale: 48000)
    }

    let exporter = AVAssetExportSession(asset: comp, presetName: AVAssetExportPresetPassthrough)!
    exporter.outputURL = outUrl
    exporter.outputFileType = .mp4
    exporter.shouldOptimizeForNetworkUse = true
    let sem2 = DispatchSemaphore(value: 0)
    exporter.exportAsynchronously { sem2.signal() }
    sem2.wait()
    try? FileManager.default.removeItem(at: videoTmp)
    if exporter.status != .completed {
        fputs("Export failed: \(String(describing: exporter.error))\n", stderr)
        exit(1)
    }
    let attrs = try FileManager.default.attributesOfItem(atPath: outUrl.path)
    let sz = (attrs[.size] as? Int64) ?? 0
    print(String(format: "WROTE %@ (%.2f MB, %.2f s, %d frames)", outUrl.path, Double(sz) / 1_048_576.0, Double(globalFrame) / Double(fps), globalFrame))
}

try main()
