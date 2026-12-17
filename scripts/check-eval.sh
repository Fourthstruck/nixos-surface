#!/usr/bin/env bash
# Fast evaluation check: confirms the flake package is the Surface-patched
# kernel for the system in pins.nix. Does not compile the kernel.
set -euo pipefail
cd "$(dirname "$0")/.."

nix --extra-experimental-features nix-command --extra-experimental-features flakes \
  eval --json \
  --apply 'k: { name = k.name; drvPath = k.drvPath; patches = map (p: p.name or "unnamed") k.kernelPatches; }' \
  .#packages.x86_64-linux.linux-surface |
python3 -c '
import json, sys
info = json.load(sys.stdin)
patches = info["patches"]
assert info["name"].startswith("linux-"), info["name"]
assert any(p.startswith("microsoft-surface-patches-linux-") for p in patches), patches
assert any(p.startswith("ms-surface/") for p in patches), patches
print("kernel:", info["name"])
print("derivation:", info["drvPath"])
print("patches:", len(patches))
'
