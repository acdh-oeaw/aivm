{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    htop    
  ];
  virtualisation.docker.enable = true;
}

