# /etc/nixos/configuration.nix  —  NixOS-WSL base, shared by win and win_ai_lab
#
# Files (all in /etc/nixos/):
#   configuration.nix                 host-specific: imports this file + host extras
#   windows-isolation-win-win-ai-lab.nix   user "agent" (no root rights, root only via
#                                     `wsl -u root`), interop off, drives root-only under
#                                     /win except D: -> /mnt/d and %UserProfile%\aivm ->
#                                     /mnt/aivm for agent, network rules
#   gpu-llama-win-ai-lab.nix          win_ai_lab only: Windows GPU driver passthrough +
#                                     llama.cpp (CUDA), llama-server user service, `oc`
#   agents.nix                       coding agents (pi, OpenCode, Claude Code), shared by every
#                                     variant; picks OpenCode from nixos-unstable automatically
#                                     if that channel is registered (step 1 below), since the
#                                     nixos-26.05 build segfaults at startup under WSL.
#                                     Their configuration is not generated here: the repo's
#                                     configs/ folder is agent's home directory and is copied
#                                     into /home/agent (step 6 below)
#   core.nix                          packages/settings shared across all platforms
#   autobuild.nix                     `nixos-rebuild switch` at every boot
#
# FIRST-TIME SETUP ON A FRESH NixOS-WSL (default user is still "nixos" with sudo)
#   1. Copy the files to /etc/nixos/
#      (keep system.stateVersion at the value your fresh install had).
#      Add the unstable channel (picked up by agents.nix for OpenCode, see above):
#        sudo nix-channel --add https://channels.nixos.org/nixos-unstable nixos-unstable
#        sudo nix-channel --update
#   2. Build once (win_ai_lab only, CUDA cache passed on the command line):
#        sudo nixos-rebuild boot \
#          --option extra-substituters https://cache.nixos-cuda.org \
#          --option extra-trusted-public-keys cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M=
#      ("boot", not "switch": the user changes and sudo disappears.)
#   3. From Windows:  wsl --shutdown
#   4. From Windows:  wsl -d <Distro> -u root exit   (activates the new generation)
#   5. From Windows:  wsl --shutdown
#   6. Copy the content of the repo's configs/ folder into /home/agent (as root; the
#      user exists since step 4), then:
#        chown -Rh agent:users /home/agent && chmod -R u+rwX,go-rwx /home/agent
#      (`chown -h`, so the links into /mnt/aivm are changed, not followed.)
#   From now on:  wsl -d <Distro>            -> user "agent" (no root rights)
#                 wsl -d <Distro> -u root    -> root (admin work, nixos-rebuild)
#
# NOTES
#   - Restart with `wsl --shutdown`, not `wsl -t <Distro>`: the latter can leave
#     stale cgroups behind and break the systemd user session.
#   - Windows side, in %UserProfile%\.wslconfig (applies to all distros):
#       [wsl2]
#       guiApplications=false   # disables WSLg: no GUI/clipboard access, frees ~1 GB VRAM

{ ... }:

{
  imports = [
    <nixos-wsl/modules>
    ./core.nix
    ./autobuild.nix
    ./agents.nix
    ./windows-isolation-win-win-ai-lab.nix
  ];

  wsl.enable = true;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It's perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "26.05"; # Did you read the comment?
}
