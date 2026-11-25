# /etc/nixos/configuration.nix  —  win_ai_lab host (adds GPU/llama-server)
# Shared base: see configuration-base-win-win-ai-lab.nix

{ ... }:

{
  imports = [
    ./configuration-base-win-win-ai-lab.nix
    #./gpu-llama-win-ai-lab.nix
  ];
}
