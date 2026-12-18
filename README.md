# nixos-surface-kernel-cache

[![Build Surface kernel](https://github.com/Fourthstruck/nixos-surface-kernel-cache/actions/workflows/build.yml/badge.svg)](https://github.com/Fourthstruck/nixos-surface-kernel-cache/actions/workflows/build.yml)
[![Latest release](https://img.shields.io/github/v/release/Fourthstruck/nixos-surface-kernel-cache)](https://github.com/Fourthstruck/nixos-surface-kernel-cache/releases/latest)
[![License: GPL-2.0-only](https://img.shields.io/badge/license-GPL--2.0--only-blue.svg)](LICENSE)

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

## Disclaimer

This project is independent and is not affiliated with, endorsed by, or
sponsored by Microsoft Corporation, the linux-surface project, or the NixOS
Foundation. Microsoft Surface, NixOS, and other names are trademarks of their
respective owners.

## License

This repository's own files are licensed under the GNU General Public License
v2.0 only (`GPL-2.0-only`), the same license as the Linux kernel. See
[`LICENSE`](LICENSE).

The distribution is license-compatible with its build inputs:

- **Linux kernel and cached kernel binaries:** `GPL-2.0-only`. The
  `linux-surface` patches are distributed under the kernel's GPL-2.0 terms or
  the licenses stated inside individual patches (`GPL-2.0-only` or
  `GPL-2.0-or-later`), all compatible with `GPL-2.0-only`.
- **Nixpkgs:** MIT.
- **nixos-hardware:** CC0-1.0.

Prebuilt kernel outputs published to the GitHub Release are GPL-2.0-only
binaries. Their corresponding source is the upstream Linux kernel release plus
the pinned `linux-surface` patches and the Nixpkgs/nixos-hardware build inputs
recorded in [`pins.nix`](pins.nix) and `nixos-hardware`; the build and module
scripts are in this repository. See [`SOURCE_OFFER.md`](SOURCE_OFFER.md), which
is also published as a release asset together with `LICENSE`, for the written
corresponding-source offer. Do not add non-GPL-compatible code, blobs, or
trimming changes to this repository or its cache.

Git and GitHub Releases serve different parts of the distribution: repository
source and build scripts are fetched from git, while prebuilt kernel binaries
are Release assets downloaded over HTTPS as a Nix binary cache. Release assets
are not stored in git history, so `git fetch`/`builtins.fetchGit` cannot fetch
them. See [Git fetch vs. binary cache downloads](#git-fetch-vs-binary-cache-downloads)
for the retrieval details.

Questions or concerns about licensing and corresponding-source availability
belong in the [Licensing concerns megathread](https://github.com/Fourthstruck/nixos-surface-kernel-cache/discussions/2).

## Supported hardware

This repository has cache targets for every device listed as supported by
[linux-surface](https://github.com/linux-surface/linux-surface/wiki/Supported-Devices-and-Features),
plus two generic `nixos-hardware` module targets. Only five dedicated
`nixos-hardware` Surface modules exist; devices without one use
`microsoft/surface/common` for kernel evaluation. The target selects which
pinned kernel package set is cached, so continue importing your device's
`nixos-hardware` module (or `microsoft/surface/common` plus model tweaks) for
non-kernel hardware configuration.

All targets currently evaluate to the same stock Surface-patched kernel
derivation and share one cached build. The flake, module, and CI evaluate every
target independently so a future hardware module with a different kernel
derivation is still built, signed, and published. Support here means the
linux-surface kernel and cached package set are available; this repository has
not tested every device on physical hardware.

### Device testing reports

CI builds and cache-checks every target, but physical hardware testing is
community-driven. If you boot the cached kernel on a Surface device, please
[open a device testing report](https://github.com/Fourthstruck/nixos-surface-kernel-cache/issues/new?template=device_testing.yml)
with your model, target name, `uname -r`, whether Nix substituted or compiled
the kernel, and what works or fails. Reports are tracked with the
`needs-testing` label:
https://github.com/Fourthstruck/nixos-surface-kernel-cache/issues?q=label%3Aneeds-testing

A report is not required to use the cache, but it is the only way the project
can record which devices have actually been verified.

### Surface Pro

| Device | Target name | Kernel module |
|---|---|---|
| Surface Pro (1st generation) | `surface-pro` | `microsoft/surface/common` |
| Surface Pro 2 | `surface-pro-2` | `microsoft/surface/common` |
| Surface Pro 3 | `surface-pro-3` | `microsoft/surface-pro/3` |
| Surface Pro 4 | `surface-pro-4` | `microsoft/surface/common` |
| Surface Pro (5th generation / 2017) | `surface-pro-5` | `microsoft/surface/common` |
| Surface Pro 6 | `surface-pro-6` | `microsoft/surface/common` |
| Surface Pro 7 | `surface-pro-7` | `microsoft/surface/common` |
| Surface Pro 7+ | `surface-pro-7-plus` | `microsoft/surface/common` |
| Surface Pro 8 | `surface-pro-8` | `microsoft/surface/common` |
| Surface Pro 9 (Intel) | `surface-pro-9` | `microsoft/surface-pro/9` |
| Surface Pro 10 | `surface-pro-10` | `microsoft/surface/common` |
| Generic Surface Pro Intel range | `surface-pro-intel` | `microsoft/surface/surface-pro-intel` |

### Surface Go

| Device | Target name | Kernel module |
|---|---|---|
| Surface Go (1st generation) | `surface-go` | `microsoft/surface/surface-go` |
| Surface Go 2 | `surface-go-2` | `microsoft/surface/surface-go` |
| Surface Go 3 | `surface-go-3` | `microsoft/surface/surface-go` |
| Surface Go 4 | `surface-go-4` | `microsoft/surface/surface-go` |

### Surface Laptop

| Device | Target name | Kernel module |
|---|---|---|
| Surface Laptop (1st generation) | `surface-laptop` | `microsoft/surface/common` |
| Surface Laptop 2 | `surface-laptop-2` | `microsoft/surface/common` |
| Surface Laptop 3 (AMD) | `surface-laptop-3-amd` | `microsoft/surface/surface-laptop-amd` |
| Surface Laptop 3 (Intel) | `surface-laptop-3-intel` | `microsoft/surface/common` |
| Surface Laptop 4 (AMD) | `surface-laptop-4-amd` | `microsoft/surface/surface-laptop-amd` |
| Surface Laptop 4 (Intel) | `surface-laptop-4-intel` | `microsoft/surface/common` |
| Surface Laptop 5 | `surface-laptop-5` | `microsoft/surface/common` |
| Surface Laptop 6 | `surface-laptop-6` | `microsoft/surface/common` |
| Surface Laptop Go (1st generation) | `surface-laptop-go` | `microsoft/surface/common` |
| Surface Laptop Go 2 | `surface-laptop-go-2` | `microsoft/surface/common` |
| Surface Laptop Go 3 | `surface-laptop-go-3` | `microsoft/surface/common` |
| Surface Laptop SE | `surface-laptop-se` | `microsoft/surface/common` |
| Generic Surface Laptop AMD range | `surface-laptop-amd` | `microsoft/surface/surface-laptop-amd` |

### Surface Laptop Studio, Surface Book, and Surface 3

| Device | Target name | Kernel module |
|---|---|---|
| Surface Laptop Studio (SLS1) | `surface-laptop-studio` | `microsoft/surface/common` |
| Surface Laptop Studio 2 (SLS2) | `surface-laptop-studio-2` | `microsoft/surface/common` |
| Surface Book (1st generation) | `surface-book` | `microsoft/surface/common` |
| Surface Book 2 | `surface-book-2` | `microsoft/surface/common` |
| Surface Book 3 | `surface-book-3` | `microsoft/surface/common` |
| Surface 3 | `surface-3` | `microsoft/surface/common` |

Devices listed by linux-surface as unsupported or as needing more data (for
example Surface Pro X, Surface Pro 9 ARM, Surface Pro 11/12, Surface Laptop 7,
and the Surface Studio line) are not cache targets here.

## Current baseline

The pins are advanced automatically when upstream `nixos-hardware` changes the
Surface kernel inputs (see [Automatic pin updates](#automatic-pin-updates)).
[`pins.nix`](pins.nix) is always authoritative. The values below record the
baseline validated on 2026-12-17 and are an example of the pinned inputs:

| Component | Value |
|---|---|
| NixOS / nixpkgs | 26.05 stable channel (`26.05.15439.9aa1957a9779`) |
| nixpkgs revision | `9aa1957a97793db1ac0df0b9f6a9d1da286a24f9` |
| nixos-hardware revision | `30df15cf202a5afb53eb10139ae6b8dc7ab2c920` |
| Surface targets | 35 targets covering every linux-surface-supported device (see table); default `surface-pro-9` |
| `hardware.microsoft-surface.kernelVersion` | `"stable"` (Surface-patched Linux `7.3.1`) |
| Kernel outputs | `out`, `modules`, `dev` |

For the current pins every target evaluates to a kernel with the matching
Surface patches, and the flake package, NixOS module, `default.nix`, and
per-target flake packages all reference it.

## Repository layout

- `pins.nix` — pinned source URLs, revisions, hashes, and the supported Surface
  hardware targets.
- `kernel.nix` — evaluates the pinned NixOS configuration for one hardware
  target and returns its Surface kernel `linuxPackages` set.
- `module.nix` — NixOS module that sets `boot.kernelPackages` to a cached target
  kernel package set and adds the GitHub Releases binary cache from `cache.nix`
  to `nix.settings`; works with or without flakes.
- `cache.nix` — public GitHub Releases cache metadata: signing public key and
  per-kernel-version release URL.
- `flake.nix` — exposes `packages`, per-target packages, `legacyPackages`, and
  `nixosModules`.
- `default.nix` — returns the default target's pinned `linuxPackages` set for
  plain Nix imports.
- `scripts/check-eval.sh` — confirms every supported target evaluates to a
  Surface-patched kernel (evaluation only, no compile).
- `scripts/update-pins.py` — checks upstream `nixos-hardware` for changed
  Surface kernel inputs, updates `pins.nix`, and computes new source hashes.
- `.github/workflows/build.yml` — validates every push/PR, manual dispatch,
  and the daily schedule; builds, signs, and publishes all supported target
  outputs when the release cache is missing or outdated, and queues follow-up
  runs when `main` advances during a long build.
- `.github/workflows/update-pins.yml` — daily full-auto check of upstream
  `nixos-hardware`; validates, commits, and pushes kernel pin updates to `main`
  and dispatches `build.yml` to publish the new versioned cache.
- `.github/ISSUE_TEMPLATE/` — bug, enhancement, hardware-support,
  device-testing, and kernel-pin issue forms with automatic category labels.
- `CODE_OF_CONDUCT.md` — community expectations, including AI-assisted
  contribution rules (understand, test, and review your code).
- `SOURCE_OFFER.md` — GPL-2.0 corresponding-source availability statement,
  published as a release asset with `LICENSE`.
- `LICENSE` — GPL-2.0-only license text.
- `AGENTS.md` — maintenance and pin-update instructions.

## 1. How the CI binary cache works

The workflow publishes a flat Nix binary cache as assets on the GitHub Release
tagged with each kernel version. For example, the `7.3.1` kernel release is
served at:

```text
https://github.com/Fourthstruck/nixos-surface-kernel-cache/releases/download/7.3.1
```

`module.nix` derives the release tag from the evaluated kernel version via
[`cache.nix`](cache.nix), so each kernel version has its own substituter URL and
its own release instead of one growing release containing assets for every
kernel version.

Each release URL serves `nix-cache-info`, `<store-hash>.narinfo`, and
`<store-hash>.nar.xz` for that kernel version. Each build signs the kernel
outputs with a Nix signing key stored only in the repository secret
`NIX_CACHE_SIGNING_KEY`. The matching public key is in
[`cache.nix`](cache.nix) and in the workflow so CI can also substitute unchanged
results from the release. **The repository must remain public** so Nix can
download the release assets without GitHub credentials.

When pins move to a newer kernel version, the workflow creates a new release
tagged with that version and leaves older kernel releases untouched. If pins
change without changing the kernel version, new content-addressed assets are
added to that version's release while older assets remain available.

The workflow needs no repository variables. It uses the automatic
`GITHUB_TOKEN` with `contents: write` permission to create/update releases,
`actions: write` permission to queue a follow-up run when needed, and
`NIX_CACHE_SIGNING_KEY` for signing. If the signing key is ever rotated, update
`cache.nix` and the GitHub secret together; the workflow reads the trusted
public key from `cache.nix`.

The `validate` job runs on pushes, pull requests, manual dispatches, and the
daily schedule (22:00 EST / 03:00 UTC; 23:00 EDT during daylight saving time).
The `build` job runs for non-PR events only: it validates first, evaluates all
supported hardware targets, groups them by kernel version, configures each
version's release as a substituter, and compiles missing outputs sequentially
(`--max-jobs 1`). For each kernel version, before signing or uploading, it
checks whether that version's release already contains `nix-cache-info`,
`LICENSE`, `SOURCE_OFFER.md`, the NAR asset for every kernel output, and
`.narinfo` files with valid signatures from the current public key. If a
version's cache is complete, signing, assembly, and upload are skipped for that
version, so a daily run with no new work is only a short cache-health check. If
anything is missing or the signing key changed, the workflow signs, assembles,
and uploads the assets to the release tagged with that kernel version. The
first build on a fresh pin set takes a while; later pushes and scheduled runs
with unchanged pins reuse the cache.

### Automatic pin updates

The [`update-pins.yml`](.github/workflows/update-pins.yml) workflow makes kernel
updates full-auto. It runs daily at 23:00 EST / 04:00 UTC (00:00 EDT during
daylight saving time), can be started manually with `workflow_dispatch`, and
runs [`scripts/update-pins.py`](scripts/update-pins.py) to:

1. Check the latest `NixOS/nixos-hardware` `master` revision for the selected
   `surface.kernelVersion` option (`"stable"` by default).
2. Compare its Surface kernel version, kernel source hash, and `linux-surface`
   patch revision/hash with those in the currently pinned `nixos-hardware`
   revision. Unrelated upstream changes are ignored.
3. If the Surface inputs changed (and the version did not move backwards), pick
   the latest `nixos-26.05` Nixpkgs revision, compute both unpacked tarball
   hashes, and rewrite the pins and comments in `pins.nix`.
4. Run `scripts/check-eval.sh` and confirm the evaluated default kernel version
   matches the upstream version. If validation fails, nothing is committed.
5. Commit the validated `pins.nix` change to `main` as `github-actions[bot]`
   and dispatch `build.yml` for `main`, because pushes made with
   `GITHUB_TOKEN` do not trigger new workflow runs. The dispatched build then
   compiles, signs, and publishes the new paths to the release tagged with that
   kernel version.

If upstream has no Surface kernel input changes, the updater exits without a
commit or build. It never compiles a kernel itself and never switches the
kernel source away from the stock `nixos-hardware` Surface-patched kernel. As
with manual updates, physical hardware testing is still community-driven; use
the [device testing report form](https://github.com/Fourthstruck/nixos-surface-kernel-cache/issues/new?template=device_testing.yml)
after trying a new kernel.

### Git fetch vs. binary cache downloads

GitHub Releases and git are separate delivery mechanisms for this repository:

- `builtins.fetchGit` and flake inputs such as
  `github:Fourthstruck/nixos-surface-kernel-cache` pull repository **source only**
  (`module.nix`, `flake.nix`, `pins.nix`, and the build scripts). They cannot
  pull GitHub Release assets.
- A release tag such as `7.3.1` is only a git tag marking source history. The
  cache files (`nix-cache-info`, `<store-hash>.narinfo`, and
  `<store-hash>.nar.xz`) are attached to the release separately and are not
  stored in git.
- Nix obtains the prebuilt kernel binaries over HTTPS from the release URL as a
  binary cache substituter. `module.nix` configures the URL for the evaluated
  kernel version, for example
  `https://github.com/Fourthstruck/nixos-surface-kernel-cache/releases/download/7.3.1`.
  Nix downloads `nix-cache-info`, `.narinfo`, and `.nar.xz` files from that URL
  when substituting.
- To retrieve the corresponding source and build definitions, clone or
  git-fetch this repository at the commit you are using and follow the pinned
  upstream revisions and hashes in [`pins.nix`](pins.nix). Each versioned
  release also attaches [`LICENSE`](LICENSE) and
  [`SOURCE_OFFER.md`](SOURCE_OFFER.md), which explains the written offer for
  corresponding source.

The workflow concurrency group allows only one active run for `main` and keeps
queued runs pending instead of cancelling active work. After a successful run,
if `main` advanced to a newer commit while the run was active and no queued run
already exists, the workflow dispatches a follow-up run for `main`. That chains
builds until the latest `main` is cached, so updates outpace a long kernel
compile without dropping the next build. A daily scheduled run that arrives
while another run is active waits for that run to finish rather than
interrupting it.

GitHub disables scheduled workflows after 60 days without repository activity;
re-enable the schedule from the Actions tab or push a commit if the repository
has been inactive for that long. Docs-only pushes (`README.md`, `AGENTS.md`,
`CODE_OF_CONDUCT.md`, `LICENSE`, `SOURCE_OFFER.md`) are ignored by the push
trigger.

## 2. Consume the cache in NixOS

Enabling the module automatically adds the cache URL for the pinned kernel
version and its public key to `nix.settings.substituters` and
`nix.settings.trusted-public-keys` (set
`hardware.surface-kernel-cache.configureSubstituter = false` if you prefer to
manage substituters yourself).

### Option A: Flake configuration

The revisions below match the example baseline above; use the current values
from [`pins.nix`](pins.nix) if the auto-updater has advanced them.

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/9aa1957a97793db1ac0df0b9f6a9d1da286a24f9";
    nixos-hardware.url = "github:NixOS/nixos-hardware/30df15cf202a5afb53eb10139ae6b8dc7ab2c920";
    surface-kernel-cache.url = "github:Fourthstruck/nixos-surface-kernel-cache";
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
    url = "https://github.com/Fourthstruck/nixos-surface-kernel-cache.git";
    ref = "main";
  };
in
{
  imports = [
    "${surfaceKernelCache}/module.nix"
    # Keep the Surface hardware module pinned to the nixos-hardware revision in
    # this repository's pins.nix so the hardware tweaks match the cached kernel.
    # ...your existing nixos-hardware import, pinned to that revision...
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

For a device other than the default Surface Pro 9, import the device's
`nixos-hardware` module if one exists, or `microsoft/surface/common` plus any
model-specific tweaks, and optionally set the target name:

```nix
imports = [
  "${nixos-hardware}/microsoft/surface/surface-go"
  surface-kernel-cache.nixosModules.default
];

hardware.surface-kernel-cache.enable = true;
hardware.surface-kernel-cache.target = "surface-go";
hardware.microsoft-surface.kernelVersion = "stable";
```

`hardware.surface-kernel-cache.target` defaults to `surface-pro-9`. The target
list covers every linux-surface-supported device, and all current targets share
the same stock kernel derivation. Selecting the target keeps the configuration
explicit if a future target needs a separate cached kernel.

### Manual substituter configuration

If you disable `configureSubstituter` or want to configure NixOS manually, use
the release URL matching your kernel version (for example, when the pinned
kernel version is `7.3.1`):

```nix
nix.settings = {
  substituters = [
    "https://github.com/Fourthstruck/nixos-surface-kernel-cache/releases/download/7.3.1"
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

`uname -r` should report the kernel version pinned in [`pins.nix`](pins.nix)
(for example, `7.3.1` for the baseline above). If Nix starts compiling the
kernel, check that the repository and the release tagged with that kernel
version are public, the cache URL and public key are trusted, the module is
enabled, and the release contains the expected `.narinfo`/`.nar.xz` assets.

## 3. Updating pins

Upstream kernel updates are full-auto. The scheduled
[`update-pins.yml`](.github/workflows/update-pins.yml) workflow checks
`NixOS/nixos-hardware` daily, updates `pins.nix` when the selected Surface
kernel inputs change, validates all supported targets, commits to `main`, and
dispatches `build.yml` to compile and publish the new versioned release. No
manual action is needed for normal upstream kernel updates. You can also start
the updater manually from the Actions tab with `workflow_dispatch`.

For a manual pin change (for example, switching `surface.kernelVersion`,
resolving an updater failure, or testing a specific upstream revision), edit
`pins.nix` and push; CI will compile and publish the new derivation to a
release tagged with the new kernel version. See [`AGENTS.md`](AGENTS.md) for
the full update and verification procedure. Keep old commits and old versioned
releases available until consumers have switched, because changing any pin
changes the kernel derivation and cache paths.

## Trade-offs

- **GitHub Releases cache:** everything stays on GitHub with no third-party
  cache account. The trade-off is that the repository must be public, the
  release assets are flat files, and the project carries the small signing and
  upload steps in its workflow instead of using a hosted cache CLI.
- **CI compile time:** Pins only need rebuilding when `pins.nix` changes or a
  new hardware target needs a distinct kernel derivation. The cached kernel is
  the full stock Surface kernel, including all drivers and debug info, so a new
  pin's first CI build is long. All current Surface targets share one kernel
  derivation.
- **Automated pin updates:** The updater follows `nixos-hardware` Surface kernel
  changes automatically and CI validates evaluation, build, and signatures, but
  physical hardware testing remains manual. Report results with the device
  testing issue form, and revert the auto-commit if a kernel needs to be rolled
  back.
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

For licensing and corresponding-source questions or concerns, comment in the
[Licensing concerns megathread](https://github.com/Fourthstruck/nixos-surface-kernel-cache/discussions/2)
instead of opening an issue.

## AI attribution

This repository is maintained with assistance from AI tools.
AI-assisted commits are authored by the human contributor's own GitHub account
and include a `Co-authored-by:` trailer identifying the AI system actually used.
