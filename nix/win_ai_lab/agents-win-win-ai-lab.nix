{ pkgs, ... }:

let
  # OpenCode comes from nixos-unstable: the version in nixos-26.05 segfaults at startup.
  # Requires the channel (as root, once; build.ps1 does this):
  #   nix-channel --add https://channels.nixos.org/nixos-unstable nixos-unstable
  #   nix-channel --update
  # Updating OpenCode later: `nix-channel --update` + `nixos-rebuild switch` (as root).
  unstable = import <nixos-unstable> { system = pkgs.stdenv.hostPlatform.system; };
in
{
  agents.user = "agent";

  agents.opencodePackage = unstable.opencode;

  agents.instructions = ''
    # Environment
    - You are running inside a disposable NixOS VM (WSL), as user 'agent'.
    - Binaries live in /run/current-system/sw/bin; /usr/bin is mostly empty.
    - /mnt/aivm/ is a folder shared from the host. Files there are the user's real files;
      everything else in the VM can be freely changed or deleted.
    - Regarding communication style, avoid "claudisms" and the general LLM filler words, which
      don't add anything to the conversation. Don't try to impress anyone or sound important. Be
      plain and straight to the point.
    - When creating git commits, only do this in a separate branch 'agent', never on 'main' or
      'master'.
  '';
}
