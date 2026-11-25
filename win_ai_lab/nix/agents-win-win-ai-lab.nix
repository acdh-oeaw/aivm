{ pkgs, ... }:

let
  # OpenCode comes from nixos-unstable: the version in nixos-26.05 segfaults at startup.
  # Requires the channel (as root, once; setup.ps1 does this):
  #   nix-channel --add https://channels.nixos.org/nixos-unstable nixos-unstable
  #   nix-channel --update
  # Updating OpenCode later: `nix-channel --update` + `nixos-rebuild switch` (as root).
  unstable = import <nixos-unstable> { system = pkgs.stdenv.hostPlatform.system; };
in
{
  agents.opencodePackage = unstable.opencode;
}
