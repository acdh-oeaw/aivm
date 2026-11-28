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

  system.stateVersion = "26.05";
}
