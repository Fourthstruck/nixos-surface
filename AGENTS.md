# Maintenance Guide

This file is for agents maintaining `nixos-surface-kernel-cache`.

## Goal

Precompile the stock NixOS Surface-patched kernel in CI and publish it to a
binary cache, while exposing the exact cached kernel to NixOS configurations
through a flake package, a plain Nix import, and a NixOS module.

Do not add driver-trimming patches, kernel config overrides, or hardware-specific
trim lists to this repository. This repository is only a build-and-cache
pipeline for the stock nixos-hardware Surface kernel.

## Hard constraints

- Preserve the Surface-patched kernel from nixos-hardware. Do not switch to a
  mainline kernel as a workaround.
- Never read, print, or commit secrets, Cachix auth tokens, private keys, or the
  owner's personal `/etc/nixos` contents (including `/etc/nixos/SECRETS`).
- Do not hardcode a Cachix token or cache credentials in tracked files. CI uses
  GitHub repository variable `CACHIX_CACHE_NAME` and secret
  `CACHIX_AUTH_TOKEN`. The public cache URL and public signing key in
  `cache.nix` are not secrets.
- Do not change repository visibility, push/publish, or add a `LICENSE` without
  owner approval. The repository is currently private (`Fourthstruck/nixos-surface`).
- Keep `module.nix` usable both from flakes and from a plain pinned
  `builtins.fetchTarball` import.
- Do not make the kernel derivation depend on the consumer's nixpkgs, overlays,
  or `nixpkgs.config`; it must stay derived only from `pins.nix` and
  `kernel.nix`.
- Preserve the README "AI attribution" section and use the repo's AI commit
  identity (`deepseek v4.1 flash 1214 <deepseek-v4.1-flash-1214@localhost>`).

## Current validated baseline

- Date: 2026-12-17
- Nixpkgs: `9aa1957a97793db1ac0df0b9f6a9d1da286a24f9`
  (NixOS 26.05.15439.9aa1957a9779)
- nixpkgs tarball sha256: `0ylixxka8if69x4q3iyx35dmvxlvi8hfwmkv4mk8mcl43z3vjmlz`
- nixos-hardware: `30df15cf202a5afb53eb10139ae6b8dc7ab2c920`
- nixos-hardware tarball sha256: `1byzvh26yvvabh7xjpdx6j2fa731c7gg3zqcv55wkaxqzn8ci2pl`
- Surface module: `microsoft/surface-pro/9`
- Kernel version option: `"stable"` -> Surface-patched Linux `7.3.1`
- Evaluated kernel derivation:
  `/nix/store/kp1j6jcw7fr69ll72h8qhkfggxsajp93-linux-7.3.1.drv`
- Outputs:
  - `out`: `/nix/store/s28z5f24an6g8mvs3d03xs2n1c8hk90r-linux-7.3.1`
  - `modules`: `/nix/store/m4fn4smz7bfxyi78riyv9xqqd6qj4pb0-linux-7.3.1-modules`
  - `dev`: `/nix/store/1ilj5nkmxz0l82rad5986qcz0c8fs5y6-linux-7.3.1-dev`

The package evaluation matches the kernel derivation that was previously
compiled and booted on the owner's Surface Pro 9 (out and modules outputs were
already present locally). `dev` was not built locally; CI builds all outputs
with `nix build '.#linux-surface^*'`.

## How cache hits work

Nix substitutes only when the consumer's derivation path matches the cached
derivation path exactly. The kernel derivation depends on:

- the Nixpkgs source revision (stdenv, build tools, kernel package expression),
- the nixos-hardware source revision (Surface patches, kernel source version and
  hash, kernel config defaults),
- the Surface module and `kernelVersion` option in `pins.nix`,
- NixOS defaults applied in `kernel.nix` (currently no extra overlays/config).

`module.nix` therefore evaluates `kernel.nix` using the repository's own pinned
sources and forces `boot.kernelPackages` to that package set. Preserve this
design. If a consumer's nixpkgs changes, the cached kernel must still be valid;
only the kernel's own derivation needs to match the cache.

## File map

- `pins.nix`: single source of truth for source URLs/revisions/hashes,
  `surface.module`, `surface.kernelVersion`, `system`, and `stateVersion`.
  `sha256` values are unpacked tarball hashes accepted by
  `builtins.fetchTarball`.
- `kernel.nix`: fetches the pinned sources, imports the pinned Nixpkgs NixOS
  evaluator with the nixos-hardware Surface module plus a minimal evaluation
  scaffold, and returns `config.boot.kernelPackages`.
- `cache.nix`: public CI binary cache metadata (`url`, `publicKey`). Empty
  strings disable automatic substituter configuration.
- `module.nix`: defines `hardware.surface-kernel-cache.enable` and
  `hardware.surface-kernel-cache.configureSubstituter` (default `true`).
  Forces `boot.kernelPackages` to the pinned `linuxPackages`; when enabled and
  cache metadata is present, adds the cache to `nix.settings.substituters` and
  `nix.settings.trusted-public-keys`. The assertions check the system matches
  `pins.system`.
- `flake.nix`: exposes:
  - `packages.x86_64-linux.default` and `.linux-surface` = kernel derivation
  - `legacyPackages.x86_64-linux.linuxPackages` = full linuxPackages set
  - `nixosModules.default` and `.surface-kernel-cache` = `module.nix`
- `default.nix`: returns the pinned `linuxPackages` for plain Nix imports.
- `scripts/check-eval.sh`: fast flake evaluation check confirming the kernel
  name and Surface patches are present.
- `.github/workflows/build.yml`:
  - `validate` runs on pushes, PRs, schedule, and manual dispatch: installs Nix
    and runs `scripts/check-eval.sh` (no kernel compile).
  - `build` runs after validation for non-PR events only when repository
    variable `CACHIX_CACHE_NAME` is set. It installs Nix/Cachix, uploads through
    `cachix-action@v18` using `CACHIX_AUTH_TOKEN`, and builds all outputs with
    `nix build '.#linux-surface^*'`.

## Validation before pushing changes

Run these locally from the repo root:

```sh
for f in pins.nix kernel.nix module.nix cache.nix default.nix flake.nix; do
  nix-instantiate --parse "$f" >/dev/null
done

NIX="nix --extra-experimental-features nix-command --extra-experimental-features flakes"

$NIX flake show
scripts/check-eval.sh

# Inspect the derivation and patches:
$NIX eval --json \
  --apply 'k: { name = k.name; drvPath = k.drvPath; patches = map (p: p.name or "unnamed") k.kernelPatches; }' \
  .#packages.x86_64-linux.linux-surface
```

Expected for the current baseline:

- `name`: `linux-7.3.1`
- `drvPath`: `/nix/store/kp1j6jcw7fr69ll72h8qhkfggxsajp93-linux-7.3.1.drv`
- patches include `microsoft-surface-patches-linux-7.3.1`, all `ms-surface/*`
  patches, and no trim or custom config patch.

Verify the non-flake module path evaluates to the same derivation. Use a
minimal evaluation config that does not include any host secrets:

```sh
nix-instantiate --eval --strict --raw -E '
  let
    e = import <nixpkgs/nixos> {
      configuration = {
        imports = [ /absolute/path/to/nixos-surface-kernel-cache/module.nix ];
        hardware.surface-kernel-cache.enable = true;
        nixpkgs.hostPlatform = "x86_64-linux";
        system.stateVersion = "26.05";
        fileSystems."/" = { device = "/dev/null"; fsType = "ext4"; };
        boot.loader.grub.enable = false;
      };
    };
  in
  e.config.boot.kernelPackages.kernel.drvPath
'
```

It must print the same `drvPath` as the flake package. This checks that the
module uses the repository pins rather than the consumer's Nixpkgs.

When `cache.nix` is populated, also verify the module adds substituter settings:

```sh
nix-instantiate --eval --strict --json -E '
  let
    e = import <nixpkgs/nixos> {
      configuration = {
        imports = [ /absolute/path/to/nixos-surface-kernel-cache/module.nix ];
        hardware.surface-kernel-cache.enable = true;
        nixpkgs.hostPlatform = "x86_64-linux";
        system.stateVersion = "26.05";
        fileSystems."/" = { device = "/dev/null"; fsType = "ext4"; };
        boot.loader.grub.enable = false;
      };
    };
  in
  {
    substituters = e.config.nix.settings.substituters;
    keys = e.config.nix.settings.trusted-public-keys;
  }
'
```

If the corresponding kernel outputs are already in the local store, a
non-building check can confirm:

```sh
nix build --no-link --print-out-paths '.#linux-surface^out'
```

Do not run `nix build '.#linux-surface^*'` locally unless you are prepared to
compile the full kernel (or the outputs are already in the store). CI performs
the full build.

## Setting up the binary cache

1. Create a public Cachix cache (the GitHub repository can remain private).
2. Set repository variable `CACHIX_CACHE_NAME` and secret `CACHIX_AUTH_TOKEN`
   with write access. Never commit the token.
3. Put the cache URL (`https://<cache>.cachix.org`) and public signing key
   (`<cache>.cachix.org-1:...`) into `cache.nix` and update README examples.
4. Commit/push; the next non-PR workflow run validates, compiles, and uploads
   all kernel outputs. Verify uploads exist in Cachix before switching
   consumers.
5. Check module `nix.settings` evaluation as shown above.

If the repository remains private and consumers use flake inputs directly from
GitHub, Nix needs GitHub credentials for fetching the flake source; plain
`builtins.fetchTarball` also requires an authenticated URL for private repos
unless the repository is public. A public Cachix binary cache is readable by
anyone regardless of repository visibility.

## Updating pins

Any pin change produces a new kernel derivation and a new cache entry. Plan
updates so the old commit/tag remains available for systems still pinned to the
old cache paths.

1. Pick a matching Nixpkgs and nixos-hardware pair.
   - Find the Nixpkgs revision, e.g. from `nixos-version --json` on an updated
     machine or the commit of the `nixos-26.05` channel.
   - Pick a nixos-hardware revision whose `microsoft/surface/common/default.nix`
     has the desired Surface kernel version under `supportedKernels` and whose
     files still live at `microsoft/surface-pro/9`.
   - Update `pins.nix` revisions, URLs, and compute both hashes:

     ```sh
     nix-prefetch-url --unpack --type sha256 \
       https://github.com/NixOS/nixpkgs/archive/<nixpkgs-rev>.tar.gz
     nix-prefetch-url --unpack --type sha256 \
       https://github.com/NixOS/nixos-hardware/archive/<nixos-hardware-rev>.tar.gz
     ```

   - Update `surface.kernelVersion` if the desired supported key changes
     (`stable` or `longterm`).
2. Run the validation steps above and record the new expected `name`/`drvPath`
   and patch expectations in `README.md` and this file. If the new Nixpkgs
   changes `stateVersion`, update `pins.stateVersion` only if required for the
   minimal evaluation scaffold; it does not affect the kernel derivation.
3. Check that `module.nix` and `kernel.nix` still parse and evaluate with the
   new sources. Optional module hooks differ between nixos-hardware revisions;
   if the Surface module path changes, update `pins.surface.module`.
4. Commit and push to `main` (or run the workflow manually). CI builds and
   publishes the new outputs.
5. Watch the workflow finish successfully and confirm the new paths are present
   in the binary cache before asking consumers to update their repo pin/flake
   input. Consumers also need to update their nixos-hardware pin if they use a
   matching hardware module revision.

## Common failure modes

- **Consumer still compiles locally:** check the cache is configured and trusted,
  cache metadata is present in `cache.nix`, the consumer references the new
  repo revision, and the module is enabled; verify the consumer's evaluated
  kernel `drvPath` equals the flake package `drvPath`.
- **CI build job skipped:** repository variable `CACHIX_CACHE_NAME` is not set,
  or the event is a pull request (validation only).
- **CI has no uploads:** `CACHIX_AUTH_TOKEN` secret is missing or the token lacks
  write access to that cache.
- **Surface patches missing:** `scripts/check-eval.sh` fails or patches list is
  wrong; check `pins.surface.module` and the nixos-hardware revision.
- **Hundreds of "unused option" warnings:** expected with nixos-hardware's
  `ignoreConfigErrors = true`; this repository does not disable options, so a
  warning usually means an upstream config symbol was renamed or removed, not a
  repo mistake. Do not add trim options to silence them.
- **GitHub runner disk space:** the workflow frees tool directories before
  building. If disk usage still exceeds the runner, reduce the kernel's debug
  output only in a separate change with owner approval, since that changes the
  kernel config and derivation.
