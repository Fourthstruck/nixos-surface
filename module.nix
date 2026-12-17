# Plain NixOS module (works from flake inputs and from a pinned fetchTarball).
{ config, lib, pkgs, ... }:
let
  cfg = config.hardware.surface-kernel-cache;
  pins = import ./pins.nix;
  cache = import ./cache.nix;
  linuxPackages = import ./kernel.nix {
    inherit pins;
    target = cfg.target;
  };
  kernelVersion = linuxPackages.kernel.version;
  cacheUrl = cache.urlFor kernelVersion;

  cacheConfigured = cacheUrl != "" && cache.publicKey != "";
in
{
  options.hardware.surface-kernel-cache = {
    enable = lib.mkEnableOption (
      "use the prebuilt Surface-patched kernel package set pinned by nixos-surface-kernel-cache"
    );

    target = lib.mkOption {
      type = lib.types.enum (builtins.attrNames pins.surface.targets);
      default = pins.surface.defaultTarget;
      description = ''
        Supported Surface hardware target from this repository's `pins.nix`.
        The target list covers every linux-surface-supported device. All
        targets currently share the same stock kernel derivation, but this
        selects the target whose pinned kernel package set is used.
      '';
    };

    configureSubstituter = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Add the public binary cache for this kernel version, recorded in
        `cache.nix`, to {option}`nix.settings.substituters` and
        {option}`nix.settings.trusted-public-keys` while the module is enabled.
        Has no effect until `cache.nix` contains a URL and public key.
      '';
    };
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      assertions = [
        {
          assertion = pkgs.stdenv.hostPlatform.system == pins.system;
          message = "hardware.surface-kernel-cache only provides packages for ${pins.system}";
        }
      ];

      # Override nixos-hardware's own boot.kernelPackages so the kernel,
      # modules, and build inputs match the paths published to the binary cache.
      boot.kernelPackages = lib.mkForce linuxPackages;
    })

    (lib.mkIf (cfg.enable && cfg.configureSubstituter && cacheConfigured) {
      nix.settings = {
        substituters = [ cacheUrl ];
        trusted-public-keys = [ cache.publicKey ];
      };
    })
  ];
}
