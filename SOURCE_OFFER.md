# Source Availability and License Notice

The prebuilt kernel outputs published on the GitHub Release tagged with each
kernel version (for example, `7.3.1`) are licensed under the GNU General Public
License v2.0 only (`GPL-2.0-only`), the same license as the Linux kernel. The
license text is in [`LICENSE`](LICENSE) and is also included as a release asset.

## Corresponding source

Each prebuilt kernel is built from:

- the upstream Linux kernel tarball whose version and hash are selected by the
  pinned `nixos-hardware` `microsoft/surface/common` module,
- the `linux-surface` patches at the revision pinned inside that pinned
  `nixos-hardware` revision,
- the Nixpkgs and `nixos-hardware` source trees at the revisions and hashes
  recorded in [`pins.nix`](pins.nix),
- the NixOS/Nix build definitions in this repository (`pins.nix`, `kernel.nix`,
  `module.nix`, and related scripts).

The exact revisions, URLs, and hashes are recorded in `pins.nix` and its pinned
`nixos-hardware` revision, and are preserved in the repository's git history.
Public copies of the corresponding source are available from those pinned
upstream locations. If a pinned upstream source is no longer reachable, request
the corresponding source through this repository's issue tracker and the
maintainers will make it available. Questions or concerns about licensing can
be raised in the [Licensing concerns megathread](https://github.com/Fourthstruck/nixos-surface-kernel-cache/discussions/2).

This written offer for corresponding source is valid for at least three years
from the date a given prebuilt binary was published.

## Retrieving source and binaries

Repository source and build definitions are retrieved with git (`git clone` or
`git fetch`) or with Nix (`builtins.fetchGit` / a flake input). A GitHub Release
tag such as `7.3.1` identifies source history in git.

Prebuilt kernel binaries, `LICENSE`, and this notice are GitHub Release assets.
They are downloaded over HTTPS by Nix as a binary cache substituter (for example
from
`https://github.com/Fourthstruck/nixos-surface-kernel-cache/releases/download/7.3.1`) and
are not stored in git history. `git fetch` and `builtins.fetchGit` retrieve
source only and cannot retrieve Release assets.
