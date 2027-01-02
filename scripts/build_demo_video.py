#!/usr/bin/env python3
"""Build Chronos-7's 1080p narrated 8-scene demo video (`docs/chronos7-demo.mp4`).

Uses pure macOS built-ins (`/usr/bin/say`, `/usr/bin/afconvert`, `swiftc` + AVFoundation):
  1. Synthesizes crisp phonetic English narration per scene + 0.70s trailing silence.
  2. Writes `build/demo_video/scenes.json` with exact measured durations.
  3. Compiles `scripts/render_demo_video.swift` and renders H.264/AAC MP4.
"""
import json
import pathlib
import struct
import subprocess
import wave

ROOT = pathlib.Path(__file__).resolve().parent.parent
BUILD = ROOT / "build" / "demo_video"
OUT_MP4 = ROOT / "docs" / "chronos7-demo.mp4"
GDS_PNG = ROOT / "docs" / "chronos7_gds_layout.png"
VOICE = "Daniel"
RATE = "188"
PAD_S = 0.65

SCENES = [
    {
        "index": 1,
        "kicker": "TINY TAPEOUT × JANE STREET ASIC",
        "title": "Chronos-7: One Format. Any Protocol.",
        "subtitle": "Most protocol emulators hard-wire fixed blocks. Chronos-7 ships five identical lanes, one 32-bit format, and real signed-off silicon: 28,210 cells, 75.48 MHz slow corner, zero DRC, zero LVS.",
        "tts": "Most protocol emulators hard-wire the protocols they know. Kronos seven hard-wires almost nothing: five identical lanes, one thirty-two-bit instruction format, and real signed-off silicon. Twenty-eight thousand two hundred ten standard cells, five foundry S-RAM macros, zero D-R-C, zero L-V-S, and seventy-five point four eight megahertz at the slow corner.",
    },
    {
        "index": 2,
        "kicker": "DESIGN METHOD",
        "title": "Minimalism Closed Timing",
        "subtitle": "Replacing a multi-format 1,121-line lane with a 462-line 1-format TTA unlocked +29.1% slow-corner fmax (75.48 vs. 58.47 MHz), −22.7% cells, −31.0% wirelength, and 3.77× faster signoff.",
        "tts": "Our previous generation missed sixty megahertz at the worst-case slow corner, topping out at fifty-eight point four seven. So we tore down the multi-format lane and built a single-format transport-triggered machine in just four hundred sixty-two lines of SystemVerilog. Minimalism paid for itself: seventy-five point four eight megahertz slow corner, twenty-two point seven percent fewer cells, thirty-one percent shorter wirelength, and signoff almost four times faster.",
    },
    {
        "index": 3,
        "kicker": "UNIQUE ARCHITECTURE",
        "title": "One Word. Zero-Host Self-Synthesis.",
        "subtitle": "Every instruction moves src → dst with guard, side-set, and delay in the lower 16 bits. On post-PnR gates (GL Test 9, CS_N=1), Lane 0 rewrites Lane 1 SRAM over XBAR dst=5..7 with 0-cycle peer jitter.",
        "tts": "Every instruction shares one thirty-two-bit layout, with delay packed inside the lower sixteen bits. That enables autonomous meta lane D-M-A with no host microcontroller. On post-layout gates, with chip-select held high forever, lane zero measures an unknown wire, synthesizes fresh instructions on-chip, rewrites lane one's S-RAM, and hot-swaps its period from twelve cycles to twenty, with zero cycles of jitter on peer lanes.",
    },
    {
        "index": 4,
        "kicker": "CONCURRENT EXECUTION & PORTFOLIO",
        "title": "Three Protocols at Once. 28 Zero-Stub Flagships.",
        "subtitle": "UART \"C7!\", SPI 0xA5/0x3C, and open-drain I2C 0x42→0x9B overlap mid-frame for 334 cycles. All 28 flagships average 28.2 words (max 82/256w), including Apple tcpdump-verified 10BASE-T UDP and ICMP.",
        "tts": "Because the five lanes are independent, different protocols run simultaneously. Here, U-art, S-P-I, and I-squared-C run together across three lanes for three hundred thirty-four overlapping mid-frame cycles, every wire decoded exact. All twenty-eight flagships ship with zero thin stubs, averaging just twenty-eight words each, including ten base T Ethernet U-D-P and I-C-M-P frames decoded cleanly by Apple's T-C-P dump.",
    },
    {
        "index": 5,
        "kicker": "BLIND FLEXIBILITY ABLATION",
        "title": "Protocols the Design Never Saw",
        "subtitle": "64/64 blind synth + live drand #6778070 (16/16 novel). Then 20 zero-tool Try-1 coding agents wrote 10 unseen protocols run verbatim on post-PnR gates: pro 10/10, flash 4/6 → 4/4 on CRC, RX & duplex.",
        "tts": "The real test is protocols that did not exist at design time. Sixty-four of sixty-four blind unknown protocols synthesized cleanly, and a post-freeze dee-rand challenge passed sixteen of sixteen. Next, twenty isolated coding agents with zero tool calls and zero retries wrote ten unseen protocols from our manual alone. On frozen post-layout gates, the pro model passed ten of ten, and three general doc clarifications lifted flash from four of six to four of four on harder C-R-C, receive, and full-duplex protocols.",
    },
    {
        "index": 6,
        "kicker": "7-LAYER VERIFICATION",
        "title": "A 228,237× Verification Loop",
        "subtitle": "64-way bit-sliced SWAR reaches 20.38 Gcyc/s (2,560/2,560 mutants in 36.6 µs). Warm Splice DAG runs in 0.576 ms. Backed by 76 pure-kernel Lean 4 theorems, 42 SBY tasks, 8 EQY, and 689k Atlas checks.",
        "tts": "Fast feedback made four silicon generations possible. Our sixty-four-way bit-sliced S-war engine hits twenty point three eight billion cycles per second, over two hundred twenty-eight thousand times faster than eye-verilog, killing two thousand five hundred sixty mutants in thirty-seven microseconds. Incremental re-verification takes zero point five eight milliseconds. And seventy-six pure-kernel Lean four theorems are audited by two independent proof kernels, alongside forty-two formal Sim-bee Yo-sis tasks.",
    },
    {
        "index": 7,
        "kicker": "$0 SILICON-PHYSICS LAB",
        "title": "Tested Beyond Ideal Simulation",
        "subtitle": "OpenSTA 6-corner PVT (±10% OCV, 3.50 ns jitter, MTBF > 10¹³ yr), 4-corner IOPATH SDF (1,430/890/580 ps), and 1.23M post-PnR GL cycles of 7/7 analog stress + 3/3 negative controls incl. 100 m Cat5 tcpdump.",
        "tts": "Without spending hundreds on custom boards, we stress-tested silicon physics directly. Open S-T-A sweeps six P-V-T corners, thermal O-C-V gradients, clock jitter, and two-flip-flop synchronizer M-T-B-F above ten to the thirteen years. Four-corner S-D-F gate-level simulations pass with zero glitches. Over one point two million gate-level cycles survive thermal drift, analog R-C I-squared-C pull-ups, E-M-I spikes, one hundred meter Cat five Ethernet decoded by T-C-P dump, and brownout resets.",
    },
    {
        "index": 8,
        "kicker": "FROZEN & REPRODUCIBLE",
        "title": "Ready for Tapeout",
        "subtitle": "17/17 silicon SHA-256 hashes frozen. 0 DRC, 0 Antenna, 0 LVS, TT Precheck & Cloud GDS PASS. Explore 38 real WASM programs in the browser playground or reproduce locally in under 9 seconds.",
        "tts": "All seventeen silicon hashes are cryptographically frozen, official Tiny Tape-out precheck and cloud G-D-S pass, and all sixteen local verification gates finish in under nine seconds. Try thirty-eight real WebAssembly programs in the live browser playground, or inspect the signed-off three-D die. Kronos seven: one format, any protocol. The minimalism is the flexibility.",
    },
]


def pad_wav(path: pathlib.Path, pad_s: float) -> float:
    with wave.open(str(path), "rb") as w:
        params = w.getparams()
        frames = w.readframes(w.getnframes())
    n_pad = int(round(params.framerate * pad_s))
    silence = b"\x00" * (n_pad * params.nchannels * params.sampwidth)
    with wave.open(str(path), "wb") as w:
        w.setparams(params)
        w.writeframes(frames + silence)
    return (params.nframes + n_pad) / float(params.framerate)


def main():
    BUILD.mkdir(parents=True, exist_ok=True)
    # 1. Generate narration WAVs
    scene_out = []
    for s in SCENES:
        idx = s["index"]
        aiff = BUILD / f"scene_{idx}.aiff"
        wav = BUILD / f"scene_{idx}.wav"
        m4a = BUILD / f"scene_{idx}.m4a"
        subprocess.run(["/usr/bin/say", "-v", VOICE, "-r", RATE, "-o", str(aiff), s["tts"]], check=True)
        subprocess.run(
            ["/usr/bin/afconvert", "-f", "WAVE", "-d", "LEI16@48000", "-c", "1", str(aiff), str(wav)],
            check=True,
        )
        aiff.unlink(missing_ok=True)
        dur = pad_wav(wav, PAD_S)
        subprocess.run(
            ["/usr/bin/afconvert", "-f", "m4af", "-d", "aac", "-b", "96000", str(wav), str(m4a)],
            check=True,
        )
        wav.unlink(missing_ok=True)
        print(f"TTS scene {idx}: {dur:.2f}s ({m4a.name})")
        scene_out.append({
            "index": idx,
            "kicker": s["kicker"],
            "title": s["title"],
            "subtitle": s["subtitle"],
            "audioPath": str(m4a),
            "duration": round(dur, 4),
        })

    manifest = {
        "width": 1920,
        "height": 1080,
        "fps": 30,
        "gdsPath": str(GDS_PNG),
        "outPath": str(OUT_MP4),
        "scenes": scene_out,
    }
    mpath = BUILD / "scenes.json"
    mpath.write_text(json.dumps(manifest, indent=2))

    # 2. Compile Swift renderer
    renderer_bin = BUILD / "render_demo_video"
    subprocess.run(
        [
            "swiftc", "-O",
            str(ROOT / "scripts" / "render_demo_video.swift"),
            "-framework", "AVFoundation",
            "-framework", "AppKit",
            "-framework", "CoreGraphics",
            "-framework", "CoreText",
            "-framework", "CoreMedia",
            "-framework", "CoreVideo",
            "-o", str(renderer_bin),
        ],
        check=True,
    )

    # 3. Render MP4
    subprocess.run([str(renderer_bin), str(mpath)], check=True)
    print(f"TOTAL_PLANNED_S={sum(x['duration'] for x in scene_out):.2f}")


if __name__ == "__main__":
    main()
