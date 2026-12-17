{
  description = "CI-built binary cache for the NixOS Microsoft Surface kernel";

  outputs = { self }:
    let
      pins = import ./pins.nix;
      kernelFor = target: (import ./kernel.nix { inherit pins target; }).kernel;
      defaultKernel = kernelFor pins.surface.defaultTarget;
      targetPackages = builtins.listToAttrs (map (name: {
        inherit name;
        value = kernelFor name;
      }) (builtins.attrNames pins.surface.targets));
    in
    {
      packages.${pins.system} = targetPackages // {
        default = defaultKernel;
        linux-surface = defaultKernel;
      };

      legacyPackages.${pins.system} = {
        linuxPackages = import ./kernel.nix { inherit pins; };
      };

      nixosModules.default = ./module.nix;
      nixosModules.surface-kernel-cache = ./module.nix;
    };
}
