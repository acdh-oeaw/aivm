{ pkgs, lib, ... }:
{
  environment.systemPackages = with pkgs; [
    jq
    python3
    htop
    uv
    nodejs
  ];
  virtualisation.docker.enable = true;

  environment.interactiveShellInit = ''
    if [ -d /mnt/aivm ] && { [ "$PWD" = "$HOME" ] || [ "$PWD" = / ]; }; then
      cd /mnt/aivm
    fi
  '';

  programs.git = {
    enable = true;
    config = {
      user.name = "agent";
      user.email = lib.mkDefault "agent";
    };
  };
}

