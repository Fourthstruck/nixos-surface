# Plain NixOS module (works from flake inputs and from a pinned fetchTarball).
{ config, lib, pkgs, ... }:
let
  cfg = config.hardware.surface-kernel-cache;
  pins = import ./pins.nix;
  linuxPackages = import ./kernel.nix { inherit pins; };
in
{
  options.hardware.surface-kernel-cache = {
    enable = lib.mkEnableOption (
      "use the prebuilt Surface-patched kernel package set pinned by nixos-surface-kernel-cache"
    );
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = pkgs.stdenv.hostPlatform.system == pins.system;
        message = "hardware.surface-kernel-cache only provides packages for ${pins.system}";
      }
    ];

    # Override nixos-hardware's own boot.kernelPackages so the kernel,
    # modules, and build inputs match the paths published to the binary cache.
    boot.kernelPackages = lib.mkForce linuxPackages;
  };
}
