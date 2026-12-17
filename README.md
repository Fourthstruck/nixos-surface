# nixos-surface-kernel-cache

A small flake and NixOS module for precompiling the NixOS Surface-patched
kernel in CI and publishing it to a binary cache.

The official `linux-surface` patches make a kernel derivation that is not in
`cache.nixos.org`, so NixOS machines using
[NixOS/nixos-hardware](https://github.com/NixOS/nixos-hardware)'s Microsoft
Surface modules normally compile the kernel locally whenever their inputs
change. This repository pins the exact Nixpkgs and nixos-hardware revisions,
builds the resulting kernel in GitHub Actions, and publishes all kernel outputs
to a binary cache. Consumer NixOS configurations subscribe to that cache and
can use the included module to reference the exact cached derivation.

This repository only caches the stock Surface kernel. It does not apply any
driver-trimming patches or other kernel configuration changes.

## Current baseline

Validated 2026-12-17:

| Component | Value |
|---|---|
| NixOS / nixpkgs | 26.05 stable channel (`26.05.15439.9aa1957a9779`) |
| nixpkgs revision | `9aa1957a97793db1ac0df0b9f6a9d1da286a24f9` |
| nixos-hardware revision | `30df15cf202a5afb53eb10139ae6b8dc7ab2c920` |
| Surface module | `microsoft/surface-pro/9` |
| `hardware.microsoft-surface.kernelVersion` | `"stable"` (Surface-patched Linux `7.3.1`) |
| Kernel outputs | `out`, `modules`, `dev` |

All pins live in [`pins.nix`](pins.nix). The flake package, the NixOS module,
and `default.nix` all evaluate the same derivation from those pins.

## Repository layout

- `pins.nix` — pinned source URLs, revisions, hashes, and Surface options.
- `kernel.nix` — evaluates the pinned NixOS configuration and returns the
  Surface kernel `linuxPackages` set.
- `module.nix` — NixOS module that sets `boot.kernelPackages` to that cached
  package set; works with or without flakes.
- `flake.nix` — exposes `packages`, `legacyPackages`, and `nixosModules`.
- `default.nix` — returns the pinned `linuxPackages` set for plain Nix imports.
- `scripts/check-eval.sh` — confirms the flake package is the Surface-patched
  kernel (evaluation only, no compile).
- `.github/workflows/build.yml` — builds all kernel outputs and publishes them
  to a Cachix cache when configured.
- `AGENTS.md` — maintenance and pin-update instructions.

## 1. Set up the CI binary cache

The included workflow publishes to [Cachix](https://cachix.org/). Create a
public Cachix cache for this repository, then add these to the GitHub
repository settings (**Settings → Secrets and variables → Actions**):

- Repository variable `CACHIX_CACHE_NAME`: the Cachix cache name.
- Repository secret `CACHIX_AUTH_TOKEN`: a write token for that cache.

The workflow runs on pushes to `main`, pull requests, a weekly schedule, and
manual dispatch. The first run compiles the kernel on the runner (allow several
hours); later runs reuse the cache for unchanged pins. Pull requests and forks
without the token can still read from the cache but do not publish to it.

Any external binary cache can be used instead of Cachix by replacing the
Cachix steps in `.github/workflows/build.yml` and telling consumers the
resulting `substituters` URL and public key.

## 2. Consume the cache in NixOS

Add the cache as a substituter and trust its public key. In a NixOS
configuration:

```nix
nix.settings = {
  substituters = [ "https://CACHE.cachix.org" ];
  trusted-public-keys = [ "CACHE.cachix.org-1:PUBLIC_KEY" ];
};
```

Get the public key from the Cachix cache settings (or from `cachix use CACHE`
on an experimental machine and copy the key it adds).

Then choose one of the two configurations below.

### Option A: Flake configuration

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/9aa1957a97793db1ac0df0b9f6a9d1da286a24f9";
    nixos-hardware.url = "github:NixOS/nixos-hardware/30df15cf202a5afb53eb10139ae6b8dc7ab2c920";
    surface-kernel-cache.url = "github:OWNER/nixos-surface-kernel-cache";
  };

  outputs = { self, nixpkgs, nixos-hardware, surface-kernel-cache, ... }: {
    nixosConfigurations.surface = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        "${nixos-hardware}/microsoft/surface-pro/9"
        surface-kernel-cache.nixosModules.default
        {
          hardware.surface-kernel-cache.enable = true;
          hardware.microsoft-surface.kernelVersion = "stable";
        }
        ./hardware-configuration.nix
        ./configuration.nix
      ];
    };
  };
}
```

### Option B: Channel / plain `configuration.nix`

Pin this repository to a commit tarball with `builtins.fetchTarball` (or
`builtins.fetchGit`) and import the module. Compute the tarball hash with:

```sh
nix-prefetch-url --unpack --type sha256 \
  https://github.com/OWNER/nixos-surface-kernel-cache/archive/REPO_REV.tar.gz
```

```nix
let
  surfaceKernelCache = builtins.fetchTarball {
    url = "https://github.com/OWNER/nixos-surface-kernel-cache/archive/REPO_REV.tar.gz";
    sha256 = "REPO_TARBALL_SHA256";
  };
in
{
  imports = [
    "${surfaceKernelCache}/module.nix"
    # Keep the Surface hardware module pinned to the nixos-hardware revision in
    # this repository's pins.nix so the hardware tweaks match the cached kernel.
    # ...your existing nixos-hardware import, pinned to 30df15cf202a5afb53eb10139ae6b8dc7ab2c920...
  ];

  hardware.surface-kernel-cache.enable = true;
  hardware.microsoft-surface.kernelVersion = "stable";

  nix.settings = {
    substituters = [ "https://CACHE.cachix.org" ];
    trusted-public-keys = [ "CACHE.cachix.org-1:PUBLIC_KEY" ];
  };
}
```

`module.nix` evaluates the kernel from its own pinned Nixpkgs and
nixos-hardware sources, so your system's `nixpkgs` can be at a different
revision without changing the kernel derivation and causing a cache miss.
The module forces `boot.kernelPackages` to that pinned package set; it does not
provide the rest of nixos-hardware's Surface tweaks (kernel parameters,
firmware, sensors, etc.), so keep importing the nixos-hardware Surface module.

If you only want to subscribe to the cache without the module, your system's
Nixpkgs and nixos-hardware revisions must match `pins.nix` exactly. Otherwise
Nix will derive different build inputs and compile locally. The module is
recommended because it makes the derivation independent of your system's
Nixpkgs revision.

Rebuild and reboot:

```sh
sudo nixos-rebuild switch
sudo reboot
uname -r
```

`uname -r` should report `7.3.1` for the baseline above. If Nix starts
compiling the kernel, check that the cache is reachable, its public key is
trusted, and the consumer is using the module (or matching pins).

## 3. Updating pins

When it is time to move to a newer kernel or nixos-hardware revision, update
`pins.nix` and push; CI will compile and publish the new derivation. See
[`AGENTS.md`](AGENTS.md) for the full update and verification procedure. Always
keep old commits/tags available until consumers have switched, because changing
any pin changes the kernel derivation and cache paths.

## Trade-offs

- **CI compile time:** Pins only need rebuilding when `pins.nix` changes. The
  cached kernel is the full stock Surface kernel, including all drivers and
  debug info, so the first CI build is long.
- **Out-of-tree kernel modules:** Packages such as ZFS or NVIDIA modules are
  built against the consumer's kernel package set and are not covered by this
  cache; they still compile locally if enabled.
- **Surface hardware tweaks:** The module only supplies the cached kernel
  package set. Continue using `nixos-hardware`'s Surface module for kernel
  parameters, firmware, and other hardware configuration.
- **Architecture:** Only `x86_64-linux` is pinned and cached.

## Before publishing publicly

- Replace `OWNER` in the README examples with your GitHub account or
  organization and set up the Cachix variable/secret.
- Choose and add a license.
