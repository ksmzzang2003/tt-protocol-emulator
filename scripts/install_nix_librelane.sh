#!/usr/bin/env bash
set -euo pipefail

echo "Installing Nix with FOSSi Foundation binary cache (native ARM64 LibreLane/OpenROAD/KLayout)..."
echo "Note: this script invokes the official Nix installer which requires your macOS sudo password."

curl --proto '=https' --tlsv1.2 -fsSL https://artifacts.nixos.org/nix-installer | \
  sh -s -- install --no-confirm --extra-conf "
extra-substituters = https://nix-cache.fossi-foundation.org
extra-trusted-public-keys = nix-cache.fossi-foundation.org:3+K59iFwXqKsL7BNu6Guy0v+uTlwsxYQxjspXzqLYQs=
extra-experimental-features = nix-command flakes
"

echo ""
echo "Done! Restart your terminal, then verify with:"
echo "  nix --version"
echo "  nix shell github:fossi-foundation/librelane --command librelane --version"
