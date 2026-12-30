#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export PATH="/nix/var/nix/profiles/default/bin:$PATH"
export PDK_ROOT="$ROOT/.tools/IHP-Open-PDK"
export PDK="ihp-sg13cmos5l"

# Optional mode: all (default) | config | harden | precheck
MODE="${1:-all}"

echo "=== Resolving cached tt-support-tools Python 3.14 extras (Nix) ==="
TT_PYENV="$(nix build --impure --no-link --print-out-paths --expr '
  let
    f = builtins.getFlake "github:librelane/librelane";
    pkgs = f.inputs.nix-eda.inputs.nixpkgs.legacyPackages.aarch64-darwin;
  in
    pkgs.python314.withPackages (ps: [ ps.gdstk ps.gitpython ps.chevron ps.configupdater ps.pytest ps.matplotlib ps.pillow ps.cairosvg ps.mistune ps.python-frontmatter ps.requests ])
')"
export TT_EXTRA_SITE="$TT_PYENV/lib/python3.14/site-packages"

nix develop github:librelane/librelane --command bash -euo pipefail -c "
  cd '$ROOT'
  export PDK_ROOT='$PDK_ROOT'
  export PDK='$PDK'
  export PYTHONPATH='$TT_EXTRA_SITE':\"\${PYTHONPATH:-}\"
  # tt/tt_tool.py invokes 'python -m librelane', ensure 'python' resolves to python3
  BINSHIM=\"\$(mktemp -d)\"
  trap 'rm -rf \"\$BINSHIM\"' EXIT
  ln -sf \"\$(command -v python3)\" \"\$BINSHIM/python\"
  ln -sf \"\$(command -v yosys)\" \"\$BINSHIM/yowasp-yosys\"
  export PATH=\"\$BINSHIM:\$PATH\"

  if [ '$MODE' = 'config' ] || [ '$MODE' = 'all' ]; then
    echo '=== [1/4] Tiny Tapeout docs & info.yaml check ==='
    python3 tt/tt_tool.py --check-docs --ihp
    echo '=== [2/4] Generating src/user_config.json & src/config_merged.json ==='
    python3 tt/tt_tool.py --create-user-config --ihp
  fi

  if [ '$MODE' = 'harden' ] || [ '$MODE' = 'all' ]; then
    echo '=== [3/4] Running LibreLane 5-metal ihp-sg13cmos5l P&R ==='
    python3 tt/tt_tool.py --harden --ihp --no-docker
    echo '=== [3b/4] Packaging tt_submission/ ==='
    python3 tt/tt_tool.py --create-tt-submission --ihp
  fi

  if [ '$MODE' = 'precheck' ] || [ '$MODE' = 'all' ]; then
    echo '=== [4/4] Running Tiny Tapeout Precheck (KLayout ihp-sg13cmos5l.drc + pin_check) ==='
    (cd tt/precheck && python3 precheck.py --gds '$ROOT/tt_submission/tt_um_chronos.gds' --tech ihp-sg13cmos5l)
  fi
"
