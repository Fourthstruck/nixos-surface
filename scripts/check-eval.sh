#!/usr/bin/env bash
# Fast evaluation check: confirms every supported hardware target evaluates to
# a Surface-patched kernel for the pinned system. Does not compile the kernel.
set -euo pipefail
cd "$(dirname "$0")/.."

mapfile -t targets < <(
  nix-instantiate --extra-experimental-features nix-command --eval --strict --json ./pins.nix |
  python3 -c 'import json, sys; print("\n".join(sorted(json.load(sys.stdin)["surface"]["targets"])))'
)
test "${#targets[@]}" -gt 0

nix --extra-experimental-features nix-command --extra-experimental-features flakes \
  eval --json .#packages.x86_64-linux \
  --apply 'pkgs: builtins.mapAttrs (name: k: {
    name = k.name;
    drvPath = k.drvPath;
    patches = map (p: p.name or "unnamed") k.kernelPatches;
  }) (builtins.removeAttrs pkgs [ "default" "linux-surface" ])' |
python3 -c '
import json, os, sys
info = json.load(sys.stdin)
expected = sys.argv[1:]
assert set(info) == set(expected), (sorted(info), sorted(expected))
for target in sorted(info):
    k = info[target]
    patches = k["patches"]
    assert k["name"].startswith("linux-"), (target, k["name"])
    assert any(p.startswith("microsoft-surface-patches-linux-") for p in patches), (target, patches)
    assert any(p.startswith("ms-surface/") for p in patches), (target, patches)
    print("{}: kernel={} derivation={} patches={}".format(
        target, k["name"], k["drvPath"], len(patches)
    ))
' "${targets[@]}"
