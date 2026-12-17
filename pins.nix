# Pinned inputs used by both the flake and the plain NixOS module.
#
# sha256 values are the unpacked tarball hashes accepted by
# builtins.fetchTarball. Recompute them after changing a revision with:
#
#   nix-prefetch-url --unpack --type sha256 \
#     https://github.com/NixOS/nixpkgs/archive/<rev>.tar.gz
{
  system = "x86_64-linux";
  stateVersion = "26.05";

  surface = {
    defaultTarget = "surface-pro-9";
    kernelVersion = "stable";

    # Hardware modules from the pinned nixos-hardware revision. All current
    # targets share microsoft/surface/common and evaluate to the same stock
    # Surface-patched kernel, but each target is evaluated independently so a
    # future module with a distinct kernel derivation is still built and cached.
    targets = {
      surface-pro-9 = {
        module = "microsoft/surface-pro/9";
        description = "Microsoft Surface Pro 9";
      };

      surface-pro-3 = {
        module = "microsoft/surface-pro/3";
        description = "Microsoft Surface Pro 3";
      };

      surface-pro-intel = {
        module = "microsoft/surface/surface-pro-intel";
        description = "Microsoft Surface Pro (generic Intel range)";
      };

      surface-go = {
        module = "microsoft/surface/surface-go";
        description = "Microsoft Surface Go (Go 1 and compatible Go range)";
      };

      surface-laptop-amd = {
        module = "microsoft/surface/surface-laptop-amd";
        description = "Microsoft Surface Laptop (AMD range)";
      };
    };
  };

  nixpkgs = {
    # NixOS 26.05 stable channel (26.05.15439.9aa1957a9779)
    rev = "9aa1957a97793db1ac0df0b9f6a9d1da286a24f9";
    url = "https://github.com/NixOS/nixpkgs/archive/9aa1957a97793db1ac0df0b9f6a9d1da286a24f9.tar.gz";
    sha256 = "0ylixxka8if69x4q3iyx35dmvxlvi8hfwmkv4mk8mcl43z3vjmlz";
  };

  nixosHardware = {
    # microsoft/surface "stable" -> Surface-patched Linux 7.3.1
    rev = "30df15cf202a5afb53eb10139ae6b8dc7ab2c920";
    url = "https://github.com/NixOS/nixos-hardware/archive/30df15cf202a5afb53eb10139ae6b8dc7ab2c920.tar.gz";
    sha256 = "1byzvh26yvvabh7xjpdx6j2fa731c7gg3zqcv55wkaxqzn8ci2pl";
  };
}
