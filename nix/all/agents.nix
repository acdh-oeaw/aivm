# Coding agents (pi, OpenCode, Claude Code), shared by every variant.
#
# This module only installs them. Their configuration is NOT generated here: the
# repo's configs/ folder is a literal mirror of /home/agent (configs/.pi/agent/ ->
# /home/agent/.pi/agent/, ...) and the host-side build scripts copy its entire
# content into the home directory once, after the first rebuild has created the
# user. Edit the files there, not this file; `nix-instantiate`/`nixos-rebuild`
# never looks at them.
#
# What stays here are the two things configs/ cannot express:
#   - the links from ~/.claude into /mnt/aivm, so Claude Code's history, projects
#     and plans live in the shared folder and survive the VM (a committed symlink
#     would not survive a git checkout on Windows, where symlinks become text
#     files). Forced (L+) at every boot, so a session VM whose /mnt/aivm differs
#     still ends up with them.
#   - the OpenCode package choice, see below.
{ config, lib, pkgs, ... }:

let
  user = config.userSeparation.user;
  group = config.users.users.${user}.group;
  home = config.users.users.${user}.home;

  # OpenCode on nixos-26.05 segfaults at startup under WSL (not reproducible on
  # linux/Incus); nixos-unstable's build doesn't. Pick it automatically whenever
  # that channel happens to be registered (scripts/win/build.bat and
  # scripts/win_ai_lab/build.bat do this), falling back to the regular one
  # otherwise, rather than hardcoding a choice per variant.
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

    # -- claude ------------------------------------------------------------------------------------
    nixpkgs.config.allowUnfreePredicate = pkg:
      builtins.elem (lib.getName pkg) [ "claude-code" ];
    systemd.tmpfiles.settings."10-claude" = {
      # Created here and not left to tmpfiles' implicit parent creation, which
      # would make it root-owned.
      "${home}/.claude".d = { mode = "0700"; inherit user group; };
      "${home}/.claude/projects"."L+".argument = "/mnt/aivm/.claude/projects";
      "${home}/.claude/history.jsonl"."L+".argument = "/mnt/aivm/.claude/history.jsonl";
      "${home}/.claude/file-history"."L+".argument = "/mnt/aivm/.claude/file-history";
      "${home}/.claude/plans"."L+".argument = "/mnt/aivm/.claude/plans";
    };
    environment.variables.IS_SANDBOX = "1";
  };
}
