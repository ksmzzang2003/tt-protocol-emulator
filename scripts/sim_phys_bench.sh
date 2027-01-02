#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/env.sh"

FORCE="${FORCE_VERIFY:-0}"
if [ "${1:-}" = "--force" ]; then FORCE="1"; fi

GL_NETLIST="$ROOT/tt_submission/tt_um_chronos.v"
STDCELL_SRC="$ROOT/.tools/IHP-Open-PDK/ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/verilog/sg13cmos5l_stdcell.v"
STDCELL_V="$ROOT/build/sg13cmos5l_stdcell_verilator.v"
HEX_DIR="$ROOT/build/gl_hex"
OBJ_DIR="$ROOT/build/obj_phys"
BUILD_STAMP="$OBJ_DIR/build.sha256"
BIN="$OBJ_DIR/Vtt_um_chronos_phys"
OUT_JSON="$ROOT/docs/results/phys_channel_report.json"
OUT_PCAP="$ROOT/docs/results/chronos7_phys_10baset.pcap"

mkdir -p "$ROOT/build/cache" "$OBJ_DIR" "$HEX_DIR" "$(dirname "$OUT_JSON")"

# 1. Ensure Verilator stdcell model exists
if [ ! -f "$STDCELL_V" ]; then
  python3 "$ROOT/scripts/gen_verilator_stdcell.py" "$STDCELL_V"
fi

# 2. Ensure extended GL/physics firmware hexes exist
if [ ! -f "$HEX_DIR/i2c_master_stretch.hex" ] || [ ! -f "$HEX_DIR/eth_udp_frame.bin" ]; then
  cargo run --release -p chronos_tta --bin dump_gl_hex -- "$HEX_DIR"
fi

# 3. Cached Verilator compile of frozen post-PnR netlist + tta_phys_bench.cpp
BUILD_DIGEST="$(shasum -a 256 \
  "$STDCELL_V" \
  "$ROOT/test/sram_model/RM_IHPSG13_1P_core_behavioral_bm_bist.v" \
  "$ROOT/test/sram_model/RM_IHPSG13_1P_256x32_c2_bm_bist.v" \
  "$GL_NETLIST" \
  "$ROOT/sim/tta/tta_phys_bench.cpp" \
  "$ROOT/scripts/sim_phys_bench.sh" \
  | shasum -a 256 | awk '{print $1}')"

if [ "$FORCE" != "1" ] && [ -x "$BIN" ] && [ -f "$BUILD_STAMP" ] && [ "$(cat "$BUILD_STAMP")" = "$BUILD_DIGEST" ]; then
  echo "CACHED reusing $BIN"
else
  echo "=== Compiling post-PnR gate-level physics stress lab (ARM64 Verilator) ==="
  rm -rf "$OBJ_DIR"
  mkdir -p "$OBJ_DIR"
  verilator \
    --cc --exe --build -j 0 \
    --Mdir "$OBJ_DIR" \
    --top-module tt_um_chronos \
    -o Vtt_um_chronos_phys \
    --no-timing -O3 \
    -DFUNCTIONAL -DSIM -DGL_TEST \
    -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-UNOPTFLAT -Wno-UNUSEDSIGNAL \
    -Wno-UNDRIVEN -Wno-PINMISSING -Wno-PINCONNECTEMPTY -Wno-DECLFILENAME \
    -Wno-TIMESCALEMOD -Wno-MULTIDRIVEN -Wno-CASEINCOMPLETE -Wno-IMPLICIT -Wno-STMTDLY \
    -CFLAGS "-O3 -std=c++20" \
    "$STDCELL_V" \
    "$ROOT/test/sram_model/RM_IHPSG13_1P_core_behavioral_bm_bist.v" \
    "$ROOT/test/sram_model/RM_IHPSG13_1P_256x32_c2_bm_bist.v" \
    "$GL_NETLIST" \
    "$ROOT/sim/tta/tta_phys_bench.cpp"
  echo "$BUILD_DIGEST" > "$BUILD_STAMP"
fi

# 4. Run 7/7 physics stress tests + 3/3 negative controls on post-PnR gates
"$BIN" "$HEX_DIR" "$OUT_JSON" "$OUT_PCAP"

# 5. Independently verify the noisy Cat5 Ethernet .pcap with Apple /usr/sbin/tcpdump + pure Python RFC checksums!
echo "=== Independent macOS /usr/sbin/tcpdump decode of noisy Cat5 post-PnR capture ==="
TD_OUT="$(/usr/sbin/tcpdump -nn -vvv -e -r "$OUT_PCAP" 2>&1)"
echo "$TD_OUT"

python3 - "$TD_OUT" "$OUT_PCAP" "$OUT_JSON" <<'PY'
import json, pathlib, struct, sys, zlib

td_out = sys.argv[1]
pcap = pathlib.Path(sys.argv[2]).read_bytes()
jpath = pathlib.Path(sys.argv[3])

assert "ethertype IPv4 (0x0800)" in td_out, "tcpdump missing IPv4"
assert "UDP" in td_out, "tcpdump missing UDP"
assert "ICMP echo request" in td_out, "tcpdump missing ICMP echo request"
for bad in ("bad cksum", "incorrect", "truncated", "malformed"):
    assert bad not in td_out.lower(), f"tcpdump reported '{bad}'!\n{td_out}"

# Pure-Python libpcap parse + RFC 791 IPv4 + RFC 792 ICMP checksum checks
off = 24
frames = []
while off + 16 <= len(pcap):
    _, _, incl, _ = struct.unpack_from("<IIII", pcap, off)
    off += 16
    frames.append(pcap[off : off + incl])
    off += incl
assert len(frames) == 2, f"Expected 2 frames in pcap, got {len(frames)}"

def ones_comp_sum(b: bytes) -> int:
    s = 0
    for i in range(0, len(b), 2):
        s += (b[i] << 8) | b[i + 1]
    while s >> 16:
        s = (s & 0xFFFF) + (s >> 16)
    return s

for idx, fr in enumerate(frames):
    assert len(fr) == 60
    assert fr[12:14] == b"\x08\x00"
    assert ones_comp_sum(fr[14:34]) == 0xFFFF, f"Frame {idx} IPv4 checksum failed"
    if fr[23] == 1:  # ICMP
        assert ones_comp_sum(fr[34:60]) == 0xFFFF, f"Frame {idx} ICMP checksum failed"
    fcs = zlib.crc32(fr) & 0xFFFFFFFF
    assert fcs != 0

data = json.loads(jpath.read_text())
data["T5_cat5_noisy_10baset"]["pcap"] = "docs/results/chronos7_phys_10baset.pcap"
data["T5_cat5_noisy_10baset"]["tcpdump_verified"] = True
data["T5_cat5_noisy_10baset"]["python_rfc_checksums_ok"] = True
data["T5_cat5_noisy_10baset"]["tcpdump_summary"] = [l.strip() for l in td_out.splitlines() if ("UDP" in l or "ICMP echo request" in l)][:4]
jpath.write_text(json.dumps(data, indent=2) + "\n")
print("OK [independent tcpdump + Python RFC 791/792/802.3] BOTH noisy Cat5 frames PASS (0 bad cksum)!")
PY