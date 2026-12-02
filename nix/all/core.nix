{ pkgs, lib, ... }:
{
  programs.git = {
    enable = true;
    config = {
      user.name = "agent";
      user.email = lib.mkDefault "agent";
    };
  };

  environment.systemPackages = with pkgs; [
    jq
    python3
    htop
    uv
    nodejs
  ];

  virtualisation.docker.rootless = {
    enable = true;
    setSocketVariable = true;
  };

  {
    services.envfs.enable = true;
  }
}
