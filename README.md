# nixos-surface-kernel-cache

A small public flake and NixOS module for precompiling the NixOS Surface-patched
kernel in CI and publishing it to a GitHub Releases binary cache.

The official `linux-surface` patches make a kernel derivation that is not in
`cache.nixos.org`, so NixOS machines using
[NixOS/nixos-hardware](https://github.com/NixOS/nixos-hardware)'s Microsoft
Surface modules normally compile the kernel locally whenever their inputs
change. This repository pins the exact Nixpkgs and nixos-hardware revisions,
builds the resulting kernel in GitHub Actions, and publishes the signed kernel
outputs to a GitHub Release. Consumer NixOS configurations subscribe to that
release URL as a Nix binary cache and use the included module to reference the
exact cached derivation.

This repository only caches the stock Surface kernel. It does not apply any
driver-trimming patches or other kernel configuration changes.

## License

Licensed under the GNU General Public License v2.0 only (`GPL-2.0-only`), the
same license as the Linux kernel. See [`LICENSE`](LICENSE).

## Supported hardware

Only the Surface Pro 9 is supported and cached by this repository for now:

| Device | `nixos-hardware` module | Status |
|---|---|---|
| Microsoft Surface Pro 9 | `microsoft/surface-pro/9` | Supported and cached |
| Other Microsoft Surface models | other `nixos-hardware` modules | Not built or cached here yet |

Supporting another Surface model requires adding its `nixos-hardware` module to
this repository's pins/evaluation and building a new cached kernel in CI.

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
  package set and adds the GitHub Releases binary cache from `cache.nix` to
  `nix.settings`; works with or without flakes.
- `cache.nix` — public GitHub Releases cache URL and signing public key.
- `flake.nix` — exposes `packages`, `legacyPackages`, and `nixosModules`.
- `default.nix` — returns the pinned `linuxPackages` set for plain Nix imports.
- `scripts/check-eval.sh` — confirms the flake package is the Surface-patched
  kernel (evaluation only, no compile).
- `.github/workflows/build.yml` — validates every push/PR, manual dispatch,
  and daily schedule; builds, signs, and publishes all kernel outputs to a
  GitHub Release when the release cache is missing or outdated.
- `.github/ISSUE_TEMPLATE/` — bug, enhancement, hardware-support, and
  kernel-pin issue forms with automatic category labels.
- `CODE_OF_CONDUCT.md` — community expectations, including AI-assisted
  contribution rules (understand, test, and review your code).
- `LICENSE` — GPL-2.0-only license text.
- `AGENTS.md` — maintenance and pin-update instructions.

## 1. How the CI binary cache works

The workflow publishes a flat Nix binary cache as assets on the GitHub Release
tagged `kernel-cache`:

```text
https://github.com/Fourthstruck/nixos-surface/releases/download/kernel-cache
```

That URL serves `nix-cache-info`, `<store-hash>.narinfo`, and
`<store-hash>.nar.xz`. Each build signs the kernel outputs with a Nix signing
key stored only in the repository secret `NIX_CACHE_SIGNING_KEY`. The matching
public key is in [`cache.nix`](cache.nix) and in the workflow so CI can also
substitute unchanged results from the release.

The release tag is reused across pin updates. Assets are content-addressed, so
new kernel builds add new assets while older pins keep working. **The
repository must remain public** so Nix can download the release assets without
GitHub credentials.

The workflow needs no repository variables. It uses the automatic
`GITHUB_TOKEN` with `contents: write` permission to create/update the release,
and `NIX_CACHE_SIGNING_KEY` for signing. If the signing key is ever rotated,
update `cache.nix`, the workflow's `extra-trusted-public-keys`, and the GitHub
secret together.

The `validate` job runs on pushes, pull requests, manual dispatches, and the
daily schedule (04:17 UTC). The `build` job runs for non-PR events only: it
validates first, substitutes from the existing release cache when available,
otherwise compiles the kernel. Before signing or uploading, it checks whether
the release already contains `nix-cache-info`, the NAR asset for every kernel
output, and `.narinfo` files with valid signatures from the current public key.
If the cache is complete, signing, assembly, and upload are skipped, so a daily
run is only a short cache-health check. If anything is missing or the signing
key changed, the workflow signs, assembles, and uploads the assets. The first
build on a fresh pin set takes a while; later pushes and scheduled runs with
unchanged pins reuse the cache.

GitHub disables scheduled workflows after 60 days without repository activity;
re-enable the schedule from the Actions tab or push a commit if the repository
has been inactive for that long. Docs-only pushes (`README.md`, `AGENTS.md`,
`CODE_OF_CONDUCT.md`, `LICENSE`) are ignored by the push trigger.

## 2. Consume the cache in NixOS

Enabling the module automatically adds the cache URL and public key to
`nix.settings.substituters` and `nix.settings.trusted-public-keys` (set
`hardware.surface-kernel-cache.configureSubstituter = false` if you prefer to
manage substituters yourself).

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

Fetch this repository's `main` branch with `builtins.fetchGit` and import the
module. No revision or tarball hash is needed, so your configuration follows
new commits and kernel pin updates from this repository:

```nix
let
  surfaceKernelCache = builtins.fetchGit {
    url = "https://github.com/Fourthstruck/nixos-surface.git";
    ref = "main";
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

Nix caches branch-based `fetchGit` lookups according to `tarball-ttl` (default
one hour). Rebuild with `sudo nixos-rebuild switch --refresh` (or add
`--option tarball-ttl 0`) to force checking `main` immediately after updating
this repository. Wait for the corresponding CI run to publish new cache assets
before rebuilding; otherwise Nix will compile a new kernel locally.

For exact reproducibility, add `rev = "COMMIT_SHA";` to the `fetchGit` call
instead of tracking `main`. `module.nix` also works from a pinned
`builtins.fetchTarball` import if you prefer tarball fetches.

`module.nix` evaluates the kernel from its own pinned Nixpkgs and
nixos-hardware sources, so your system's `nixpkgs` can be at a different
revision without changing the kernel derivation and causing a cache miss.
The module forces `boot.kernelPackages` to that pinned package set; it does not
provide the rest of nixos-hardware's Surface tweaks (kernel parameters,
firmware, sensors, etc.), so keep importing the nixos-hardware Surface module.

### Manual substituter configuration

If you disable `configureSubstituter` or want to configure NixOS manually:

```nix
nix.settings = {
  substituters = [
    "https://github.com/Fourthstruck/nixos-surface/releases/download/kernel-cache"
  ];
  trusted-public-keys = [
    "fourthstruck-nixos-surface-1:HPVnriiA9wSGC5s3EL/BbfttAADPGYAzxW7d7Gr0LuA="
  ];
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
compiling the kernel, check that the repository and `kernel-cache` release are
public, the cache URL and public key are trusted, the module is enabled, and the
release contains the expected `.narinfo`/`.nar.xz` assets.

## 3. Updating pins

When it is time to move to a newer kernel or nixos-hardware revision, update
`pins.nix` and push; CI will compile and publish the new derivation to the same
release cache. See [`AGENTS.md`](AGENTS.md) for the full update and verification
procedure. Always keep old commits and old release assets available until
consumers have switched, because changing any pin changes the kernel derivation
and cache paths.

## Trade-offs

- **GitHub Releases cache:** everything stays on GitHub with no third-party
  cache account. The trade-off is that the repository must be public, the
  release assets are flat files, and the project carries the small signing and
  upload steps in its workflow instead of using a hosted cache CLI.
- **CI compile time:** Pins only need rebuilding when `pins.nix` changes. The
  cached kernel is the full stock Surface kernel, including all drivers and
  debug info, so a new pin's first CI build is long.
- **Out-of-tree kernel modules:** Packages such as ZFS or NVIDIA modules are
  built against the consumer's kernel package set and are not covered by this
  cache; they still compile locally if enabled.
- **Surface hardware tweaks:** The module only supplies the cached kernel
  package set. Continue using `nixos-hardware`'s Surface module for kernel
  parameters, firmware, and other hardware configuration.
- **Architecture:** Only `x86_64-linux` is pinned and cached.

## Contributing and issues

Please follow [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md). AI-assisted
contributions are allowed as long as contributors understand, test, and review
their code and can explain it during review.

Use the issue templates to categorize reports: bug reports get `bug`;
improvements get `enhancement`; hardware requests get `hardware` and
`enhancement`; kernel pin updates get `kernel` and `cache`. Additional labels
include `surface-pro-9`, `documentation`, `question`, `needs-testing`,
`ai-assisted`, `good first issue`, and `help wanted`.

## AI attribution

This repository was created and is maintained with assistance from
**DeepSeek V4.1 Flash 1214** (`deepseek-v4.1-flash-1214`, via OpenCode).
AI-assisted commits use the git identity
`deepseek v4.1 flash 1214 <deepseek-v4.1-flash-1214@localhost>`.
