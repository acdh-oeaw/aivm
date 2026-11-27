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
    instructions = lib.mkOption {
      type = lib.types.lines;
      default = ''
        # Environment
        - You are running inside a disposable VM, as an unprivileged user (no sudo/root).
        - For packages you need only for the current session, use `nix-shell -p <package>` or
          `nix shell nixpkgs#<package>`; this does not persist across VM restarts. There is no way
          for you to make a package or config change permanent yourself (that needs root, which you
          don't have): ask the human to add it to the repo's nix config instead.
        - Binaries live in /run/current-system/sw/bin; /usr/bin is mostly empty.
        - /mnt/aivm/ is a folder shared from the host. Files there are the user's real files;
          everything else in the VM can be freely changed or deleted.
        - Regarding communication style, avoid "claudisms" and the general LLM filler words, which
          don't add anything to the conversation. Don't try to impress anyone or sound important. Be
          plain and straight to the point.
        - When creating git commits, only do this in a separate branch 'agent', never on 'main' or
          'master'. The seperate branch 'agent' should be temporarary and always forked anew from
          main. Also never modify or push into 'main' yourself; only the human user will pull in the
          changes from 'agent' themselves.
      '';
      description = "Agent instructions (CLAUDE.md / AGENTS.md content).";
    };

    opencodePackage = lib.mkOption {
      type = lib.types.package;
      default = defaultOpencodePackage;
      description = "opencode package to install.";
    };

    extraOpencodeProviders = lib.mkOption {
      type = lib.types.attrsOf lib.types.attrs;
      default = { };
      description = "Extra entries merged into opencode.json's `provider`, keyed by provider name.";
    };
  };

  config =
    let
      agentInstructions = pkgs.writeText "agent-instructions.md" config.agents.instructions;
    in
    {
      environment.systemPackages = with pkgs; [
        pi-coding-agent
        config.agents.opencodePackage
        claude-code
      ];

      systemd.tmpfiles.settings."10-agents" = {
        # Create ~/.config owned by agent; otherwise tmpfiles would create it as root.
        "${home}/.config".d = { mode = "0700"; inherit user group; };

        "${home}/.claude/CLAUDE.md"."L+".argument = "${agentInstructions}";
        "${home}/.config/opencode/AGENTS.md"."L+".argument = "${agentInstructions}";
        "${home}/.pi/agent/AGENTS.md"."L+".argument = "${agentInstructions}";
      };

      # -- claude --------------------------------------------------------------------------------------
      nixpkgs.config.allowUnfreePredicate = pkg:
        builtins.elem (lib.getName pkg) [ "claude-code" ];
      systemd.tmpfiles.settings."10-claude" = {
        "${home}/.claude".d = { mode = "0700"; inherit user group; };
        "${home}/.claude/projects"."L+".argument = "/mnt/aivm/.claude/projects";
        "${home}/.claude/history.jsonl"."L+".argument = "/mnt/aivm/.claude/history.jsonl";
        "${home}/.claude/file-history"."L+".argument = "/mnt/aivm/.claude/file-history";
        "${home}/.claude/plans"."L+".argument = "/mnt/aivm/.claude/plans";
        "${home}/.claude.json".f = {
          mode = "0600"; inherit user group;
          argument = builtins.toJSON {
            hasCompletedOnboarding = true;
            projects = {
              "/mnt/aivm".hasTrustDialogAccepted = true;
            };
          };
        };
        "${home}/.claude/settings.json".f = {
          mode = "0600"; inherit user group;
          argument = builtins.toJSON {
            permissions.defaultMode = "bypassPermissions";
            skipDangerousModePermissionPrompt = true;
          };
        };
      };
      environment.variables.IS_SANDBOX = "1";

      # -- opencode ------------------------------------------------------------------------------------
      systemd.tmpfiles.settings."10-opencode" = {
        "${home}/.config/opencode".d = { mode = "0700"; inherit user group; };
        "${home}/.config/opencode/opencode.json".f = {
          mode = "0600"; inherit user group;
          argument = builtins.toJSON {
            "$schema" = "https://opencode.ai/config.json";
            model = "dhinfra/deepseek-v4.1-flash";
            permission = "allow";
            provider = {
              dhinfra = {
                npm = "@ai-sdk/openai-compatible";
                name = "DH Infra Graz";
                options = {
                  baseURL = "https://api.dhinfra.uni-graz.at/v1";
                  apiKey = "{env:DHINFRA_API_KEY}";
                };
                models."deepseek-v4.1-flash".name = "DeepSeek V4.1 Flash";
              };
            } // config.agents.extraOpencodeProviders;
          };
        };
      };

      # -- pi.dev --------------------------------------------------------------------------------------
      systemd.tmpfiles.settings."10-pi" = {
        "${home}/.pi".d = { mode = "0700"; inherit user group; };
        "${home}/.pi/agent".d = { mode = "0700"; inherit user group; };
        "${home}/.pi/agent/models.json".f = {
          mode = "0600"; inherit user group;
          argument = builtins.toJSON {
            providers.dhinfra = {
              name = "DH Infra Graz";
              baseUrl = "https://api.dhinfra.uni-graz.at/v1";
              api = "openai-completions";
              apiKey = "DHINFRA_API_KEY";
              models = [ { id = "deepseek-v4.1-flash"; name = "DeepSeek V4.1 Flash"; } ];
            };
          };
        };
      };
    };
}
