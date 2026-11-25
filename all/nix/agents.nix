{ config, lib, pkgs, ... }:

{
  options.agents = {
    opencodePackage = lib.mkOption {
      type = lib.types.package;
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
    environment.variables.IS_SANDBOX = "1";
  };
}
