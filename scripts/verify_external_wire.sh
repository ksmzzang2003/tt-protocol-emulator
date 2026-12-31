#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PCAP="$ROOT/docs/results/chronos_10baset_capture.pcap"
CAP_JSON="$ROOT/docs/results/external_wire_captures.json"
OUT_JSON="$ROOT/docs/results/external_wire_verify.json"

if [ ! -f "$PCAP" ] || [ ! -f "$CAP_JSON" ]; then
  echo "ERROR: Missing $PCAP or $CAP_JSON — run chronos_interop first!" >&2
  exit 1
fi

TCPDUMP_OUT="$(/usr/sbin/tcpdump -nn -vvv -e -r "$PCAP" 2>&1)"
echo "=== Independent macOS /usr/sbin/tcpdump decode of Verilated 10BASE-T wire capture ==="
echo "$TCPDUMP_OUT"

python3 - "$TCPDUMP_OUT" "$CAP_JSON" "$OUT_JSON" <<'PY'
import json, pathlib, sys

td_out = sys.argv[1]
cap = json.loads(pathlib.Path(sys.argv[2]).read_text())
out_path = pathlib.Path(sys.argv[3])

# 1. Verify tcpdump decoded BOTH Ethernet frames with ZERO checksum errors!
assert "ethertype IPv4 (0x0800)" in td_out, "tcpdump did not see IPv4 ethertype!"
assert "ICMP echo request" in td_out, "tcpdump did not decode ICMP echo request!"
assert "UDP" in td_out, "tcpdump did not decode UDP frame!"
assert "bad cksum" not in td_out.lower(), f"tcpdump found bad IP checksum!\n{td_out}"
assert "incorrect" not in td_out.lower(), f"tcpdump found incorrect checksum!\n{td_out}"
assert "truncated" not in td_out.lower(), f"tcpdump saw truncated packet!\n{td_out}"

# 2. Pure-Python independent CRC checks (zero shared code with Rust or SystemVerilog)
def crc16_modbus(bs):
    c = 0xFFFF
    for b in bs:
        c ^= b
        for _ in range(8):
            c = ((c >> 1) ^ 0xA001) if (c & 1) else (c >> 1)
    return c

def crc16_usb(bs):
    c = 0xFFFF
    for b in bs:
        c ^= b
        for _ in range(8):
            c = ((c >> 1) ^ 0xA001) if (c & 1) else (c >> 1)
    return (~c) & 0xFFFF

def crc32_ieee(bs):
    import zlib
    return zlib.crc32(bytes(bs)) & 0xFFFFFFFF

mb = cap["modbus_rtu_bytes"]
assert len(mb) == 8, f"Expected 8 Modbus bytes, got {len(mb)}"
mb_exp = crc16_modbus(mb[:6])
mb_got = mb[6] | (mb[7] << 8)
assert mb_got == mb_exp == 0x0BC4, f"Modbus CRC mismatch: got {mb_got:#x} exp {mb_exp:#x}"

icmp_f = cap["eth_icmp_frame_bytes"]
icmp_fcs_got = int(cap["eth_icmp_fcs"], 16)
icmp_fcs_exp = crc32_ieee(icmp_f)
assert icmp_fcs_got == icmp_fcs_exp, f"ICMP FCS mismatch: {icmp_fcs_got:#x} vs {icmp_fcs_exp:#x}"

udp_f = cap["eth_udp_frame_bytes"]
udp_fcs_got = int(cap["eth_udp_fcs"], 16)
udp_fcs_exp = crc32_ieee(udp_f)
assert udp_fcs_got == udp_fcs_exp, f"UDP FCS mismatch: {udp_fcs_got:#x} vs {udp_fcs_exp:#x}"

usb_hid = cap["usb_hid_report_bytes"]
usb_crc_got = int(cap["usb_hid_crc16"], 16)
usb_crc_exp = crc16_usb(usb_hid)
assert usb_crc_got == usb_crc_exp, f"USB CRC16 mismatch: {usb_crc_got:#x} vs {usb_crc_exp:#x}"

ds_frame = int(cap["dshot600_frame"], 16)
pkt12 = ds_frame >> 4
csum_exp = (pkt12 ^ (pkt12 >> 4) ^ (pkt12 >> 8)) & 0xF
assert (ds_frame & 0xF) == csum_exp, "DShot600 checksum mismatch!"

report = {
    "tool": "/usr/sbin/tcpdump + independent Python zlib/CRC checks",
    "pcap_file": "docs/results/chronos_10baset_capture.pcap",
    "tcpdump_ok": True,
    "tcpdump_output": td_out,
    "checks": {
        "eth_ipv4_icmp_tcpdump": "PASS (0 bad cksum, zlib IEEE CRC32 verified)",
        "eth_ipv4_udp_tcpdump": "PASS (0 bad cksum, zlib IEEE CRC32 verified)",
        "modbus_rtu_crc16_0xa001": f"PASS (0x{mb_got:04x})",
        "usb_ls_hid_crc16": f"PASS (0x{usb_crc_got:04x})",
        "dshot600_xor_csum": f"PASS (0x{ds_frame:04x})",
    },
    "all_passed": True,
}
out_path.write_text(json.dumps(report, indent=2) + "\n")
print("OK [verify_external_wire] tcpdump + independent Python checks ALL PASSED!")
PY
