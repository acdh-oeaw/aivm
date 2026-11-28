{ config, lib, pkgs, ... }:

let
  user = config.userSeparation.user;
  group = config.users.users.${user}.group;
  home = config.users.users.${user}.home;

  unstableAvailable = (builtins.tryEval <nixos-unstable>).success;
  defaultOpencodePackage =
    if unstableAvailable
    then (import <nixos-unstable> { system = pkgs.stdenv.hostPlatform.system; }).opencode
    else pkgs.opencode;
in
{
  options.agents = {
    opencodePackage = lib.mkOption {
      type = lib.types.package;
      default = defaultOpencodePackage;
      description = "opencode package to install.";
    };
  };

  config = {
    environment.systemPackages = with pkgs; [
      pi-coding-agent
      config.agents.opencodePackage
      claude-code
    ];

    nixpkgs.config.allowUnfreePredicate = pkg:
      builtins.elem (lib.getName pkg) [ "claude-code" ];
  };
}
