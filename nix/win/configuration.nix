# /etc/nixos/configuration.nix  —  win host (no GPU/llama-server)
# Shared base: see configuration-base-win-win-ai-lab.nix

{ ... }:

{
  imports = [
    ./configuration-base-win-win-ai-lab.nix
  ];
}
