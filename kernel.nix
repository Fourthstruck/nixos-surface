# Evaluate a NixOS Surface kernel package set using only the pinned inputs
# from pins.nix. The returned attribute set is the same linuxPackages value
# nixos-hardware exposes as boot.kernelPackages, so a NixOS module can assign
# it to boot.kernelPackages and CI can build linuxPackages.kernel from it.
{ pins ? import ./pins.nix
, target ? pins.surface.defaultTarget
}:
let
  surfaceTarget = pins.surface.targets.${target};
  kernelVersion = surfaceTarget.kernelVersion or pins.surface.kernelVersion;

  nixpkgsSrc = builtins.fetchTarball {
    url = pins.nixpkgs.url;
    sha256 = pins.nixpkgs.sha256;
  };
  nixosHardwareSrc = builtins.fetchTarball {
    url = pins.nixosHardware.url;
    sha256 = pins.nixosHardware.sha256;
  };

  evaluated = import "${nixpkgsSrc}/nixos" {
    system = pins.system;
    configuration =
      { modulesPath, ... }:
      {
        imports = [
          "${nixosHardwareSrc}/${surfaceTarget.module}"
        ];

        hardware.microsoft-surface.kernelVersion = kernelVersion;

        nixpkgs.hostPlatform = pins.system;
        system.stateVersion = pins.stateVersion;

        # Minimal evaluation scaffold. None of this affects the kernel build;
        # it only lets the NixOS module system evaluate boot.kernelPackages.
        fileSystems."/" = {
          device = "/dev/null";
          fsType = "ext4";
        };
        boot.loader.grub.enable = false;
      };
  };
in
evaluated.config.boot.kernelPackages
