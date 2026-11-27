# Separation of "agent" from root, shared by every variant: a regular user with no
# way to root (no sudo/doas/su, no wheel, no docker group) and no usable root
# password. How root stays reachable despite that is variant-specific (`wsl -u
# root`, or incus's own exec user) and lives in that variant's own file.
#
# Fixed uid: variant-specific files rely on it matching (mount/idmap options,
# firewall rules checked at build time, where user names don't exist yet). Check
# with `id -u agent` on an existing VM before changing.
{ config, lib, ... }:

{
  options.userSeparation = {
    user = lib.mkOption {
      type = lib.types.str;
      default = "agent";
      description = "Unprivileged user agents run as.";
    };

    uid = lib.mkOption {
      type = lib.types.int;
      default = 1000;
      description = "Fixed uid for userSeparation.user.";
    };
  };

  config =
    let
      user = config.userSeparation.user;
      uid = config.userSeparation.uid;
    in
    {
      users.users.${user} = {
        inherit uid;
        isNormalUser = true;

        # Do not add root-equivalent groups here (wheel, docker, libvirtd, lxd).
        extraGroups = lib.mkForce [ ];
      };

      # No privilege escalation tools
      security.sudo.enable = false;
      security.sudo-rs.enable = false;
      security.doas.enable = false;
      security.pam.services.su.requireWheel = true;

      # Root has no usable password; each variant reaches it some other way.
      users.users.root.hashedPassword = "!";

      # Trusted Nix users are effectively root.
      nix.settings.trusted-users = [ "root" ];

      ##########################################################################
      # Docker: rootless for `user`
      ##########################################################################
      # `user` is not in the "docker" group (root-equivalent, see above), so it
      # cannot reach core.nix's rootful daemon. Give it a rootless one instead,
      # running as its own systemd user service against its auto-assigned
      # subordinate uid/gid range rather than the "docker" group or a root daemon.
      virtualisation.docker.enable = lib.mkForce false;
      virtualisation.docker.rootless = {
        enable = true;
        setSocketVariable = true;
      };
    };
}
