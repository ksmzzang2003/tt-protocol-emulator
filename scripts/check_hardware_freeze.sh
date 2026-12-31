#!/usr/bin/env bash
# Cryptographic Hardware Freeze check for signed-off Chronos-5.2 silicon (phase10-architecture-formal-v1).
# Ensures RTL, SRAM blackbox, LibreLane config, SDC, PDN, and info.yaml stay bit-for-bit frozen
# while firmware, formal proofs, benchmarks, browser demos, and host SDKs iterate rapidly.
#
# Usage:
#   ./scripts/check_hardware_freeze.sh            # Verify current files match docs/results/hardware_freeze.sha256
#   ./scripts/check_hardware_freeze.sh --record   # Record/update SHA-256 manifest from current files
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MANIFEST="$ROOT/docs/results/hardware_freeze.sha256"

FROZEN_FILES=(
  "info.yaml"
  "src/chronos_isa_defs.svh"
  "src/chronos_sram_bb.v"
  "src/chronos_fifo.sv"
  "src/chronos_crc32.sv"
  "src/chronos_line_unit.sv"
  "src/chronos_lane.sv"
  "src/chronos_xbar.sv"
  "src/chronos_host_spi.sv"
  "src/chronos_pin_matrix.sv"
  "src/tt_um_chronos.sv"
  "src/config.json"
  "src/chronos.sdc"
  "src/tracks.info"
  "src/pdn_cfg.tcl"
  "odb_stripes.py"
  "librelane_plugin_sram_pdn.py"
)

cd "$ROOT"

if [ "${1:-}" = "--record" ]; then
  mkdir -p "$(dirname "$MANIFEST")"
  shasum -a 256 "${FROZEN_FILES[@]}" > "$MANIFEST"
  echo "OK   [hw-freeze] recorded ${#FROZEN_FILES[@]} SHA-256 hashes -> docs/results/hardware_freeze.sha256"
  exit 0
fi

if [ ! -f "$MANIFEST" ]; then
  echo "FAIL [hw-freeze] missing $MANIFEST (run with --record first)" >&2
  exit 1
fi

shasum -a 256 -c "$MANIFEST" >/dev/null
echo "OK   [hw-freeze] ${#FROZEN_FILES[@]}/${#FROZEN_FILES[@]} frozen silicon files match Chronos-5.2 (phase10-architecture-formal-v1) SHA-256"
