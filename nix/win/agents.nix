{ config, lib, pkgs, ... }:

let
  user = config.agents.user;
  group = config.users.users.${user}.group;
  home = config.users.users.${user}.home;
in
{
  options.agents = {
    user = lib.mkOption {
      type = lib.types.str;
      description = "User the agents run as; their configs live in its home.";
    };

    instructions = lib.mkOption {
      type = lib.types.lines;
      description = "Agent instructions (CLAUDE.md / AGENTS.md content), host-specific.";
    };

    opencodePackage = lib.mkOption {
      type = lib.types.package;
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
