#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/nix_env.sh"

# Optional mode: all (default) | config | harden | precheck | fast-pnr | fast-drc
MODE="${1:-all}"
shift || true

cd "$ROOT"

case "$MODE" in
  config)
    echo "=== [1/4] Tiny Tapeout docs & info.yaml check ==="
    python3 tt/tt_tool.py --check-docs --ihp
    echo "=== [2/4] Generating src/user_config.json & src/config_merged.json ==="
    python3 tt/tt_tool.py --create-user-config --ihp
    ;;
  harden)
    echo "=== [3/4] Running LibreLane 5-metal ihp-sg13cmos5l P&R (cached Nix env) ==="
    python3 tt/tt_tool.py --harden --ihp --no-docker
    echo "=== [3b/4] Packaging tt_submission/ ==="
    python3 tt/tt_tool.py --create-tt-submission --ihp
    ;;
  fast-pnr)
    echo "=== [FAST-PNR] Synthesis -> Floorplan -> PDN -> Place -> CTS -> GRT -> Post-GRT STA (skipping DRT/Magic/LVS) ==="
    python3 tt/tt_tool.py --create-user-config --ihp
    rm -rf "$ROOT/runs/fast" && mkdir -p "$ROOT/runs/fast"
    python3 -m librelane --manual-pdk --pdk-root "$PDK_ROOT" --pdk "$PDK" --run-tag fast --force-run-dir "$ROOT/runs/fast" \
      --to OpenROAD.STAMidPNR-3 \
      "$ROOT/src/config_merged.json"
    ;;
  fast-drc)
    GDS="${1:-$ROOT/tt_submission/tt_um_chronos.gds}"
    OUT_XML="$ROOT/build/fast_drc_beol.xml"
    mkdir -p "$ROOT/build"
    echo "=== [FAST-DRC] KLayout BEOL-only DRC (feol=false, no_recommended=true) on $GDS ==="
    "$KLAYOUT_BIN" -b -zz \
      -r "$PDK_ROOT/$PDK/libs.tech/klayout/tech/drc/ihp-sg13cmos5l.drc" \
      -rd "input=$GDS" \
      -rd "report=$OUT_XML" \
      -rd "top_cell=tt_um_chronos" \
      -rd "run_mode=deep" \
      -rd "thr=10" \
      -rd "feol=false" \
      -rd "beol=true" \
      -rd "offgrid=true" \
      -rd "no_recommended=true"
    python3 - "$OUT_XML" <<'PY'
import sys, xml.etree.ElementTree as ET
tree = ET.parse(sys.argv[1])
items = tree.getroot().findall(".//item")
print(f"OK   [fast-drc] BEOL violation items = {len(items)} ({sys.argv[1]})")
if items:
    sys.exit(1)
PY
    ;;
  precheck)
    GDS="${1:-$ROOT/tt_submission/tt_um_chronos.gds}"
    echo "=== [4/4] Running Tiny Tapeout Precheck (KLayout ihp-sg13cmos5l.drc + pin_check) on $GDS ==="
    (cd tt/precheck && python3 precheck.py --gds "$GDS" --tech ihp-sg13cmos5l)
    ;;
  all)
    echo "=== [1/4] Tiny Tapeout docs & info.yaml check ==="
    python3 tt/tt_tool.py --check-docs --ihp
    echo "=== [2/4] Generating src/user_config.json & src/config_merged.json ==="
    python3 tt/tt_tool.py --create-user-config --ihp
    echo "=== [3/4] Running LibreLane 5-metal ihp-sg13cmos5l P&R (cached Nix env) ==="
    python3 tt/tt_tool.py --harden --ihp --no-docker
    echo "=== [3b/4] Packaging tt_submission/ ==="
    python3 tt/tt_tool.py --create-tt-submission --ihp
    echo "=== [4/4] Running Tiny Tapeout Precheck (KLayout ihp-sg13cmos5l.drc + pin_check) ==="
    (cd tt/precheck && python3 precheck.py --gds "$ROOT/tt_submission/tt_um_chronos.gds" --tech ihp-sg13cmos5l)
    ;;
  *)
    echo "Usage: $0 {all|config|harden|fast-pnr|fast-drc [gds]|precheck [gds]}" >&2
    exit 1
    ;;
esac