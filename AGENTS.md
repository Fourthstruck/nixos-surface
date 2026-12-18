# Maintenance Guide

This file is for agents maintaining `nixos-surface-kernel-cache`.

## Goal

Precompile the stock NixOS Surface-patched kernel in CI and publish it to a
GitHub Releases binary cache, while exposing the exact cached kernel to NixOS
configurations through a flake package, a plain Nix import, and a NixOS module.

Do not add driver-trimming patches, kernel config overrides, or hardware-specific
trim lists to this repository. This repository is only a build-and-cache
pipeline for the stock nixos-hardware Surface kernel.

## Hard constraints

- Preserve the Surface-patched kernel from nixos-hardware. Do not switch to a
  mainline kernel as a workaround.
- Never read, print, or commit secrets, Nix signing private keys, GitHub tokens,
  or anyone's personal `/etc/nixos` contents (including `/etc/nixos/SECRETS`).
- Do not hardcode a signing private key or GitHub token in tracked files. CI
  uses GitHub secret `NIX_CACHE_SIGNING_KEY` and the automatic `GITHUB_TOKEN`.
  The public cache URL and public signing key in `cache.nix` are not secrets.
- Do not change repository visibility or license without maintainer approval.
  The repository must be public on GitHub under `GPL-2.0-only`, matching the
  Linux kernel. Public visibility is required so GitHub Release assets can be
  used as an unauthenticated Nix substituter.
- Keep `module.nix` usable from flakes and from plain `builtins.fetchGit`
  (repo-tracking or pinned) and pinned `builtins.fetchTarball` imports.
- Do not make the kernel derivation depend on the consumer's nixpkgs, overlays,
  or `nixpkgs.config`; it must stay derived only from `pins.nix` and
  `kernel.nix`.
- Preserve the README "License" and "AI attribution" sections.
- Author and commit changes as the human contributor making them, using that
  contributor's own git identity or GitHub noreply address. Never impersonate
  another contributor, the repository owner, or an AI system, and never use
  someone else's personal email.
- If an AI system contributed significantly, disclose it with a
  `Co-authored-by:` trailer using the identity of the AI system actually used
  (for example, `Co-authored-by: Agent Name <agent@example.invalid>`). Do not
  hardcode one contributor's account or one AI identity for everyone.
- Keep cache metadata in `cache.nix` as the single source for the public key
  and versioned release URLs; CI and `module.nix` both evaluate it.
- Keep the pin updater conservative. `.github/workflows/update-pins.yml` and
  `scripts/update-pins.py` may only advance `pins.nix` when upstream
  `nixos-hardware` changes the selected Surface kernel inputs, must keep the
  configured `surface.kernelVersion` key, must never downgrade the pinned
  kernel version, must validate all targets with `scripts/check-eval.sh` before
  committing, and must dispatch `build.yml` after pushing because pushes made
  with `GITHUB_TOKEN` do not trigger workflows.

## Current validated baseline

The full-auto updater may advance the pins after this baseline was recorded.
[`pins.nix`](pins.nix) is authoritative; the values below are the baseline
validated on 2026-12-17:

- Date: 2026-12-17
- Nixpkgs: `9aa1957a97793db1ac0df0b9f6a9d1da286a24f9`
  (NixOS 26.05.15439.9aa1957a9779)
- nixpkgs tarball sha256: `0ylixxka8if69x4q3iyx35dmvxlvi8hfwmkv4mk8mcl43z3vjmlz`
- nixos-hardware: `30df15cf202a5afb53eb10139ae6b8dc7ab2c920`
- nixos-hardware tarball sha256: `1byzvh26yvvabh7xjpdx6j2fa731c7gg3zqcv55wkaxqzn8ci2pl`
- Surface targets: 35 targets covering every linux-surface-supported device,
  default `surface-pro-9`, from `pins.surface.targets`
- Kernel version option: `"stable"` -> Surface-patched Linux `7.3.1`
- Evaluated kernel derivation:
  `/nix/store/kp1j6jcw7fr69ll72h8qhkfggxsajp93-linux-7.3.1.drv`
- Outputs:
  - `out`: `/nix/store/s28z5f24an6g8mvs3d03xs2n1c8hk90r-linux-7.3.1`
  - `modules`: `/nix/store/m4fn4smz7bfxyi78riyv9xqqd6qj4pb0-linux-7.3.1-modules`
  - `dev`: `/nix/store/1ilj5nkmxz0l82rad5986qcz0c8fs5y6-linux-7.3.1-dev`
- Release cache tag: kernel version (`7.3.1` for the current baseline)
- Cache URL: `(import ./cache.nix).urlFor "7.3.1"` (see `cache.nix`)
- Signing key name: the public key identifier in `cache.nix`

The package evaluation matches the kernel derivation that was previously
compiled and booted on a Surface Pro 9 (out and modules outputs were already
present locally). `dev` was not built locally; CI builds all outputs for every
supported target with per-target packages (`nix build '.#linux-surface^*'`
builds the default target; CI enumerates all target packages). All 35 targets
currently evaluate to the same derivation because devices without a dedicated
module use `microsoft/surface/common`, which is also imported by the dedicated
Surface modules.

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
  `surface.defaultTarget`, `surface.targets` (target name -> nixos-hardware
  module and description), `surface.kernelVersion`, `system`, and
  `stateVersion`. `sha256` values are unpacked tarball hashes accepted by
  `builtins.fetchTarball`.
- `kernel.nix`: fetches the pinned sources, imports the pinned Nixpkgs NixOS
  evaluator with the selected target's nixos-hardware Surface module plus a
  minimal evaluation scaffold, and returns `config.boot.kernelPackages`.
- `cache.nix`: public GitHub Releases binary cache metadata. `publicKey` is the
  trusted Nix signing key; `releaseTagFor` and `urlFor` map a kernel version to
  its versioned GitHub Release tag and substituter URL.
- `module.nix`: defines `hardware.surface-kernel-cache.enable`,
  `hardware.surface-kernel-cache.target` (defaults to `surface.defaultTarget`),
  and `hardware.surface-kernel-cache.configureSubstituter` (default `true`).
  Forces `boot.kernelPackages` to the selected target's pinned
  `linuxPackages`; when enabled and cache metadata is present, adds the cache
  for that package set's kernel version (`cache.urlFor
  linuxPackages.kernel.version`) to `nix.settings.substituters` and
  `nix.settings.trusted-public-keys`. The assertions check the system matches
  `pins.system`.
- `flake.nix`: exposes:
  - `packages.x86_64-linux.default` and `.linux-surface` = default target kernel
  - `packages.x86_64-linux.<target>` = kernel for each entry in
    `pins.surface.targets`
  - `legacyPackages.x86_64-linux.linuxPackages` = full default
    `linuxPackages` set
  - `nixosModules.default` and `.surface-kernel-cache` = `module.nix`
- `default.nix`: returns the default target's pinned `linuxPackages` for plain
  Nix imports.
- `scripts/check-eval.sh`: fast flake evaluation check confirming every target
  package evaluates to a kernel with the expected name and Surface patches.
- `scripts/update-pins.py`: daily updater helper that fetches the latest
  `NixOS/nixos-hardware` `master` revision and its Surface module, parses the
  selected `supportedKernels` entry and `linux-surface` patch pin, compares
  them with the currently pinned revision, and (when they changed and the
  version did not move backwards) fetches the latest `nixos-<stateVersion>`
  Nixpkgs revision, computes both unpacked tarball hashes with
  `nix-prefetch-url --unpack --type sha256`, and rewrites the revision, URL,
  hash, and explanatory comments for the `nixpkgs` and `nixosHardware` blocks
  in `pins.nix`. It does not commit, dispatch, or compile a kernel.
- `.github/workflows/update-pins.yml`:
  - Runs daily at 23:00 EST / 04:00 UTC (`schedule`; 00:00 EDT during daylight
    saving time) and on `workflow_dispatch`, with `contents: write` and
    `actions: write` permissions.
  - Runs `scripts/update-pins.py`; if `pins.nix` changed, parses it, runs
    `scripts/check-eval.sh`, and checks that the evaluated default kernel
    version matches the upstream version before doing anything else.
  - Commits the validated `pins.nix` change to `main` only if `main` has not
    advanced since checkout, then dispatches `build.yml` for `main` so the new
    versioned release cache is built. Failed validation leaves the working tree
    uncommitted and fails the run for maintainer attention.
  - Does not modify `surface.targets`, `surface.kernelVersion`, `cache.nix`,
    releases, or consumer configurations.
- `.github/workflows/build.yml`:
  - Triggers on pushes to `main` (excluding docs-only paths), pull requests,
    manual dispatch, and daily at 22:00 EST / 03:00 UTC (`schedule`; 23:00 EDT
    during daylight saving time).
  - `validate` runs on all triggers: installs Nix and runs
    `scripts/check-eval.sh` (no kernel compile).
  - `build` runs after validation for non-PR events with `contents: write` and
    `actions: write`. It enumerates all per-target flake packages, groups targets
    by evaluated kernel version, reads cache metadata from `cache.nix`, and
    configures each version's GitHub Release URL as a substituter. It
    builds/substitutes all output paths with `nix build --max-jobs 1 ... '^'`
    (deduplicated with `sort -u`). For each kernel version it checks whether the
    release tagged with that version already has `nix-cache-info`, `LICENSE`,
    `SOURCE_OFFER.md`, the NAR asset referenced by each output's `.narinfo`, and
    valid signatures from the current public key. If complete, signing,
    assembly, and upload are skipped for that version. Otherwise it signs the
    outputs using `NIX_CACHE_SIGNING_KEY`, assembles a flat `file://` binary
    cache per version, rewrites `nar/` URLs to flat asset names, uploads the
    assets (including `LICENSE` and `SOURCE_OFFER.md`) to the GitHub Release
    tagged with that kernel version via `gh release create`/`gh release
    upload`, and refreshes the release title and notes. The signature
    verification also makes a signing-key rotation republish existing paths
    automatically once the public key is updated.
  - Concurrency uses a single group per ref with `cancel-in-progress: false`, so
    active work is never interrupted. After a successful run, if `main` moved
    to a newer commit while the run was active and no run is already queued,
    the workflow dispatches a follow-up `build.yml` run for `main`; this chains
    builds until the latest `main` cache is complete.
- `.github/ISSUE_TEMPLATE/`: issue forms for bugs, enhancements, hardware
  support, device testing reports, and kernel pin updates; templates apply
  `bug`, `enhancement`, `hardware`, `needs-testing`, `kernel`, and `cache`
  labels.
- `CODE_OF_CONDUCT.md`: community expectations and AI-assisted contribution
  policy (understand, test, and review all code).
- `SOURCE_OFFER.md`: GPL-2.0 corresponding-source availability statement.
- `LICENSE`: GPL-2.0-only license text. Both `LICENSE` and `SOURCE_OFFER.md`
  are copied into the release cache assets by the workflow.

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

Expected for the 2026-12-17 baseline (auto-updates will change these values;
inspect the evaluated package for the current pins):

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

Verify the module adds substituter settings:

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

Expected entries must match the values in `cache.nix` evaluated for the target's
kernel version (`7.3.1` for the current baseline):

- substituter: `(import ./cache.nix).urlFor "7.3.1"`, i.e.
  `https://github.com/Fourthstruck/nixos-surface/releases/download/7.3.1`
- key: `(import ./cache.nix).publicKey`

If the corresponding kernel outputs are already in the local store, a
non-building check can confirm:

```sh
nix build --no-link --print-out-paths '.#linux-surface^out'
```

Do not run `nix build '.#linux-surface^*'` locally unless you are prepared to
compile the full kernel (or the outputs are already in the store). CI performs
the full build.

## Setting up or rotating the cache signing key

The cache URL is derived from the kernel version in `cache.nix`. Only the
signing key needs setup:

1. Generate a Nix signing key pair without printing the private key. Use the
   key name matching the public key identifier in `cache.nix`:

   ```sh
   umask 077
   keyfile=$(mktemp)
   key_name='<key-name-from-cache.nix>'
   nix --extra-experimental-features nix-command key generate-secret \
     --key-name "$key_name" > "$keyfile"
   gh secret set NIX_CACHE_SIGNING_KEY \
     -R "$(gh repo view --json nameWithOwner -q .nameWithOwner)" < "$keyfile"
   nix --extra-experimental-features nix-command key convert-secret-to-public < "$keyfile"
   rm -f "$keyfile"
   ```

2. Put the printed public key into `cache.nix`'s `publicKey`. The workflow and
   `module.nix` both read it from there.
3. Commit/push. The workflow validates, builds/substitutes, signs, and uploads
   the cache assets to the GitHub Release tagged with the current kernel
   version (for example `7.3.1`).
4. Verify that release contains `nix-cache-info`, `.narinfo`, and `.nar.*`
   assets, and that the versioned cache URL is publicly reachable.
5. Check module `nix.settings` evaluation as shown above.

After rotating the key, existing paths signed with the old key must be
re-uploaded with a signature from the new key (a workflow run with the new key
does this); consumers need the new public key before they can substitute.

## Updating pins

The cache releases are versioned by kernel version. Any pin change produces a
new kernel derivation and new hash-addressed release assets. When the kernel
version changes, a new release is created for that version; re-pinning patches
or Nixpkgs within the same kernel version adds assets to that version's release.
Old assets and old versioned releases stay available so systems pinned to older
commits keep substituting.

### Automatic updates

`.github/workflows/update-pins.yml` checks upstream daily and runs
`scripts/update-pins.py`. It updates `pins.nix` only when the selected
`surface.kernelVersion` entry's kernel version, kernel hash, or `linux-surface`
patch pin in upstream `nixos-hardware` `master` differs from the currently
pinned `nixos-hardware` revision, and refuses to move to an older kernel
version. It keeps the existing `surface.kernelVersion` key (`stable` or
`longterm`) and the existing target list.

When an update is needed, it picks the latest `nixos-<stateVersion>` branch
revision of `NixOS/nixpkgs`, computes both tarball hashes, rewrites the
`nixpkgs` and `nixosHardware` blocks in `pins.nix`, validates all targets with
`scripts/check-eval.sh`, commits to `main` as `github-actions[bot]`, and
dispatches `build.yml`. If validation fails, the workflow fails without
committing; inspect the failed run and update pins manually or fix the updater.
The updater can also be run manually with `workflow_dispatch` from the Actions
tab.

Manual steps remain the fallback for a planned option switch, an updater
failure, or a specific upstream revision:

1. Pick a matching Nixpkgs and nixos-hardware pair.
   - Find the Nixpkgs revision, e.g. from `nixos-version --json` on an updated
     machine or the commit of the `nixos-26.05` channel.
   - Pick a nixos-hardware revision whose `microsoft/surface/common/default.nix`
     has the desired Surface kernel version under `supportedKernels` and whose
     supported Surface module paths still exist (compare against
     `pins.surface.targets`).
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
   if Surface module paths change, update `pins.surface.targets` (and add or
   remove targets there when hardware support changes).
4. Commit and push to `main` (or run the workflow manually). CI builds, signs,
   and uploads the new assets to the release tagged with the new kernel version
   (or the existing release if the kernel version is unchanged).
5. Watch the workflow finish successfully and confirm the new paths are present
   in the versioned release cache before asking consumers to update their repo
   pin/flake input. Consumers also need to update their nixos-hardware pin if
   they use a matching hardware module revision.

## Common failure modes

- **Consumer still compiles locally:** check the repository and the release
  tagged with the kernel version are public, `cache.nix`'s URL/public key are
  trusted, the consumer references the new repo revision, and the module is
  enabled; verify the consumer's evaluated kernel `drvPath` equals the flake
  package `drvPath`. Remember that `fetchGit` retrieves source only; cached
  binaries come from the HTTPS release substituter.
- **404 fetching `nix-cache-info`:** the repository is private, the release for
  that kernel version does not exist yet, or the first CI build for that version
  has not uploaded assets.
- **CI has no uploads / release fails:** the secret `NIX_CACHE_SIGNING_KEY` is
  missing, or the workflow lacks `contents: write` permission. If follow-up
  queueing fails, check that the workflow has `actions: write` permission.
- **Signature verification fails:** `cache.nix`'s `publicKey` does not match the
  current signing key (or the secret does not match it), or the release assets
  were overwritten with unsigned paths; re-run the workflow.
- **Surface patches missing:** `scripts/check-eval.sh` fails or patches list is
  wrong; check `pins.surface.targets` and the nixos-hardware revision.
- **Hundreds of "unused option" warnings:** expected with nixos-hardware's
  `ignoreConfigErrors = true`; this repository does not disable options, so a
  warning usually means an upstream config symbol was renamed or removed, not a
  repo mistake. Do not add trim options to silence them.
- **GitHub runner disk space:** the workflow frees tool directories before
  building. If disk usage still exceeds the runner, reduce the kernel's debug
  output only in a separate change with maintainer approval, since that changes
  the kernel config and derivation.
