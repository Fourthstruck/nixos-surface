{
  description = "CI-built binary cache for the NixOS Microsoft Surface kernel";

  outputs = { self }:
    let
      pins = import ./pins.nix;
      linuxPackages = import ./kernel.nix { inherit pins; };
      kernel = linuxPackages.kernel;
    in
    {
      packages.${pins.system} = {
        default = kernel;
        linux-surface = kernel;
      };

      legacyPackages.${pins.system} = {
        linuxPackages = linuxPackages;
      };

      nixosModules.default = ./module.nix;
      nixosModules.surface-kernel-cache = ./module.nix;
    };
}
