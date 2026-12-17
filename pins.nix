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
    module = "microsoft/surface-pro/9";
    kernelVersion = "stable";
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
