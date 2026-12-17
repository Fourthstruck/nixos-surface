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
maintainers will make it available.

This written offer for corresponding source is valid for at least three years
from the date a given prebuilt binary was published.
