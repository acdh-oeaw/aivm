{ config, pkgs, ... }:

let
  user = "root";
  group = config.users.users.${user}.group;
  home = config.users.users.${user}.home;

  agentInstructions = pkgs.writeText "agent-instructions.md" ''
    # Environment
    - You are running inside a disposable NixOS VM (Incus), as root.
    - Permanent packages go into /mnt/aivm/additions.nix. After adding to it, run `nixos-rebuild
      switch` yourself.
    - Binaries live in /run/current-system/sw/bin; /usr/bin is mostly empty.
    - /mnt/aivm/ is a folder shared from the host. Files there are the user's real files;
      everything else in the VM can be freely changed or deleted.
    - Regarding communication style, avoid "claudisms" and the general LLM filler words, which
      don't add anything to the conversation. Don't try to impress anyone or sound important. Be
      plain and straight to the point.
    - When creating git commits, only do this in a separate branch 'agent', never on 'main' or
      'master'.
  '';
in
{
  agents.opencodePackage = pkgs.opencode;

  systemd.tmpfiles.settings."10-agents" = {
    # Create ~/.config owned by agent; otherwise tmpfiles would create it as root.
    "${home}/.config".d = { mode = "0700"; inherit user group; };

    "${home}/.claude/CLAUDE.md"."L+".argument = "${agentInstructions}";
    "${home}/.config/opencode/AGENTS.md"."L+".argument = "${agentInstructions}";
    "${home}/.pi/agent/AGENTS.md"."L+".argument = "${agentInstructions}";
  };

  # -- claude ----------------------------------------------------------------------------------------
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

  # -- opencode --------------------------------------------------------------------------------------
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
        };
      };
    };
  };

  # -- pi.dev ----------------------------------------------------------------------------------------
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
}
