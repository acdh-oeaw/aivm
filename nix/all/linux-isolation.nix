{ config, lib, ... }:

{
  imports = [ ./user-separation.nix ];

  environment.interactiveShellInit = ''
    if [ "$(id -u)" = 0 ] && [ -z "$AIVM_ROOT_SHELL" ]; then
      cd ${config.users.users.${config.userSeparation.user}.home}
      exec runuser -w CLAUDE_CODE_OAUTH_TOKEN,DHINFRA_API_KEY -u ${config.userSeparation.user} -- bash
    fi
  '';
}
