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

    # Device targets from linux-surface's supported device list. Devices with
    # a dedicated nixos-hardware module use it; devices without one use
    # microsoft/surface/common so only the kernel is evaluated here. Consumers
    # still import their device's nixos-hardware module (or common plus custom
    # tweaks) for non-kernel hardware configuration.
    targets = {
      # Surface Pro
      surface-pro-9 = {
        module = "microsoft/surface-pro/9";
        description = "Microsoft Surface Pro 9 (Intel)";
      };

      surface-pro-3 = {
        module = "microsoft/surface-pro/3";
        description = "Microsoft Surface Pro 3";
      };

      surface-pro-intel = {
        module = "microsoft/surface/surface-pro-intel";
        description = "Microsoft Surface Pro (generic Intel range)";
      };

      surface-pro = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Pro (1st generation)";
      };

      surface-pro-2 = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Pro 2";
      };

      surface-pro-4 = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Pro 4";
      };

      surface-pro-5 = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Pro (5th generation / 2017)";
      };

      surface-pro-6 = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Pro 6";
      };

      surface-pro-7 = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Pro 7";
      };

      surface-pro-7-plus = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Pro 7+";
      };

      surface-pro-8 = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Pro 8";
      };

      surface-pro-10 = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Pro 10";
      };

      # Surface Go
      surface-go = {
        module = "microsoft/surface/surface-go";
        description = "Microsoft Surface Go (1st generation)";
      };

      surface-go-2 = {
        module = "microsoft/surface/surface-go";
        description = "Microsoft Surface Go 2";
      };

      surface-go-3 = {
        module = "microsoft/surface/surface-go";
        description = "Microsoft Surface Go 3";
      };

      surface-go-4 = {
        module = "microsoft/surface/surface-go";
        description = "Microsoft Surface Go 4";
      };

      # Surface Laptop
      surface-laptop-amd = {
        module = "microsoft/surface/surface-laptop-amd";
        description = "Microsoft Surface Laptop (generic AMD range)";
      };

      surface-laptop = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Laptop (1st generation)";
      };

      surface-laptop-2 = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Laptop 2";
      };

      surface-laptop-3-amd = {
        module = "microsoft/surface/surface-laptop-amd";
        description = "Microsoft Surface Laptop 3 (AMD)";
      };

      surface-laptop-3-intel = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Laptop 3 (Intel)";
      };

      surface-laptop-4-amd = {
        module = "microsoft/surface/surface-laptop-amd";
        description = "Microsoft Surface Laptop 4 (AMD)";
      };

      surface-laptop-4-intel = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Laptop 4 (Intel)";
      };

      surface-laptop-5 = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Laptop 5";
      };

      surface-laptop-6 = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Laptop 6";
      };

      surface-laptop-go = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Laptop Go (1st generation)";
      };

      surface-laptop-go-2 = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Laptop Go 2";
      };

      surface-laptop-go-3 = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Laptop Go 3";
      };

      surface-laptop-se = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Laptop SE";
      };

      # Surface Laptop Studio
      surface-laptop-studio = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Laptop Studio (SLS1)";
      };

      surface-laptop-studio-2 = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Laptop Studio 2 (SLS2)";
      };

      # Surface Book
      surface-book = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Book (1st generation)";
      };

      surface-book-2 = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Book 2";
      };

      surface-book-3 = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface Book 3";
      };

      # Surface 3
      surface-3 = {
        module = "microsoft/surface/common";
        description = "Microsoft Surface 3";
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
