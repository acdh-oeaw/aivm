{ config, lib, ... }:

{
  environment.interactiveShellInit = ''
    if [ "$(id -u)" = 0 ]; then
      machinectl -q shell ${config.userSeparation.user}@
    fi
    if [ -d /mnt/aivm ] && { [ "$PWD" = "$HOME" ] || [ "$PWD" = / ]; }; then
      cd /mnt/aivm
    fi
  '';
}
