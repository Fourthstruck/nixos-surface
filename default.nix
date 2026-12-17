# Convenience import for non-flake use:
#   boot.kernelPackages = lib.mkForce (import (builtins.fetchTarball { ... }));
import ./kernel.nix { }
