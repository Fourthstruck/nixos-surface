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
use the included module to reference the exact cached derivation.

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
  package set and optionally configures the binary cache from `cache.nix`; works
  with or without flakes.
- `cache.nix` — public URL and signing public key for the CI binary cache.
- `flake.nix` — exposes `packages`, `legacyPackages`, and `nixosModules`.
- `default.nix` — returns the pinned `linuxPackages` set for plain Nix imports.
- `scripts/check-eval.sh` — confirms the flake package is the Surface-patched
  kernel (evaluation only, no compile).
- `.github/workflows/build.yml` — validates every push/PR; builds all kernel
  outputs and publishes them to Cachix when the cache variable is configured.
- `AGENTS.md` — maintenance and pin-update instructions.

## 1. Set up the CI binary cache

The included workflow publishes to [Cachix](https://cachix.org/). Create a
public Cachix cache (the source repository can stay private), then add these to
the GitHub repository settings (**Settings → Secrets and variables → Actions**):

- Repository variable `CACHIX_CACHE_NAME`: the Cachix cache name.
- Repository secret `CACHIX_AUTH_TOKEN`: a write token for that cache.

Also put the cache's public URL and signing public key in `cache.nix`:

```nix
{
  url = "https://CACHE.cachix.org";
  publicKey = "CACHE.cachix.org-1:PUBLIC_KEY";
}
```

The `validate` job runs on every push, pull request, schedule, and manual
dispatch. The `build` job runs for non-PR events only once
`CACHIX_CACHE_NAME` is set; the first run compiles the kernel on the runner
(allow several hours), and later runs reuse the cache for unchanged pins.
Without the variable, pushes only run fast validation.

Any external binary cache can be used instead of Cachix by replacing the
Cachix steps in `.github/workflows/build.yml` and setting `cache.nix` to the
resulting URL and public key.

## 2. Consume the cache in NixOS

Once `cache.nix` is populated, enabling the module automatically adds the
cache URL and public key to `nix.settings.substituters` and
`nix.settings.trusted-public-keys`. No separate `nix.settings` block is
required (set `hardware.surface-kernel-cache.configureSubstituter = false` if
you prefer to manage substituters yourself).

### Option A: Flake configuration

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/9aa1957a97793db1ac0df0b9f6a9d1da286a24f9";
    nixos-hardware.url = "github:NixOS/nixos-hardware/30df15cf202a5afb53eb10139ae6b8dc7ab2c920";
    surface-kernel-cache.url = "github:Fourthstruck/nixos-surface";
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
  https://github.com/Fourthstruck/nixos-surface/archive/REPO_REV.tar.gz
```

If the repository is private, fetching that tarball (or a flake input from it)
requires GitHub authentication configured for Nix, or the repository must be
public. The public Cachix cache itself needs no authentication.

```nix
let
  surfaceKernelCache = builtins.fetchTarball {
    url = "https://github.com/Fourthstruck/nixos-surface/archive/REPO_REV.tar.gz";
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
}
```

`module.nix` evaluates the kernel from its own pinned Nixpkgs and
nixos-hardware sources, so your system's `nixpkgs` can be at a different
revision without changing the kernel derivation and causing a cache miss.
The module forces `boot.kernelPackages` to that pinned package set; it does not
provide the rest of nixos-hardware's Surface tweaks (kernel parameters,
firmware, sensors, etc.), so keep importing the nixos-hardware Surface module.

### Manual substituter configuration

If `cache.nix` is not populated yet or you disable
`configureSubstituter`, add the cache settings manually:

```nix
nix.settings = {
  substituters = [ "https://CACHE.cachix.org" ];
  trusted-public-keys = [ "CACHE.cachix.org-1:PUBLIC_KEY" ];
};
```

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
trusted, the module is enabled, and the binary cache has been populated by a CI
run.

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
- **Private repository:** Cachix can publish a public binary cache from a
  private repository. Consumers only need the public cache URL/key; they do not
  need access to this GitHub repository once they have pinned its commit (unless
  they use a flake input from a private repo, which requires GitHub credentials
  configured for Nix).
- **Out-of-tree kernel modules:** Packages such as ZFS or NVIDIA modules are
  built against the consumer's kernel package set and are not covered by this
  cache; they still compile locally if enabled.
- **Surface hardware tweaks:** The module only supplies the cached kernel
  package set. Continue using `nixos-hardware`'s Surface module for kernel
  parameters, firmware, and other hardware configuration.
- **Architecture:** Only `x86_64-linux` is pinned and cached.

## AI attribution

This repository was created and is maintained with assistance from
**DeepSeek V4.1 Flash 1214** (`deepseek-v4.1-flash-1214`, via OpenCode).
AI-assisted commits use the git identity
`deepseek v4.1 flash 1214 <deepseek-v4.1-flash-1214@localhost>`.

## Before publishing publicly

- Choose and add a license.
- Keep `cache.nix` updated whenever the Cachix cache name or public key changes.
