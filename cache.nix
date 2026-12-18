# Public binary cache metadata used by module.nix.
#
# CI publishes one GitHub Release per kernel version, tagged with that version
# (for example `7.3.1`). Each release holds only the flat Nix binary cache
# assets for that kernel version, so old kernel releases remain available when
# pins move to a newer kernel.
{
  publicKey = "fourthstruck-nixos-surface-1:HPVnriiA9wSGC5s3EL/BbfttAADPGYAzxW7d7Gr0LuA=";

  releaseTagFor = version: version;
  urlFor = version:
    "https://github.com/Fourthstruck/nixos-surface-kernel-cache/releases/download/${version}";
}
