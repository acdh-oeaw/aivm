# Separation of "agent" from root on the Incus VM. "agent" vs root itself is
# user-separation.nix, shared with every variant; this file is what's specific
# to Incus on top of it.
#
# Incus has no WSL-style "default user" exec setting: `incus exec <vm> -- bash`
# always starts as root. Hand off to agent ourselves instead, for interactive
# shells only; environment.interactiveShellInit never runs for non-interactive
# invocations, so this does not affect scripts/linux/build.sh's own
# `bash -lc '...'` calls or `nixos-rebuild`.
#
# -w/--whitelist-environment matters, specifically *not* -p/--preserve-environment:
# scripts/linux/build.sh forwards authentication tokens via `incus config set <vm>
# environment.KEY=value`, which incus injects into every exec'd process's
# environment, including this one, and those two need to survive the handoff.
# --preserve-environment keeps the *entire* calling environment, HOME/USER
# included, so agent would inherit root's HOME (EACCES the moment anything tries
# to write under it) instead of its own; the whitelist carries over only the vars
# named, letting runuser set HOME/USER/LOGNAME for agent normally.
#
# To reach root interactively instead (e.g. to edit /etc/nixos by hand), skip
# the handoff with:
#   incus exec <vm> --env AIVM_ROOT_SHELL=1 -- bash
{ config, lib, ... }:

{
  imports = [ ./user-separation.nix ];

  environment.interactiveShellInit = ''
    if [ "$(id -u)" = 0 ] && [ -z "$AIVM_ROOT_SHELL" ]; then
      # runuser (no --login) keeps the caller's cwd, not the target's home;
      # agent can't even cd into /root (no permission on the directory itself,
      # root's own login dir), so leaving cwd there breaks anything run
      # afterwards that resolves it. cd as root, who can go anywhere, first.
      cd ${config.users.users.${config.userSeparation.user}.home}
      exec runuser -w CLAUDE_CODE_OAUTH_TOKEN,DHINFRA_API_KEY -u ${config.userSeparation.user} -- bash
    fi
  '';
}
