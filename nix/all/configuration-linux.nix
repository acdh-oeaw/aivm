{ modulesPath, lib, ... }:

{
  imports = [
    "${modulesPath}/virtualisation/incus-virtual-machine.nix"
    ./incus.nix
    ./core.nix
    ./autobuild.nix
    ./agents.nix
    ./agent-skills.nix
    ./user-separation.nix
    ./login-linux.nix
  ];

  networking = {
    dhcpcd.enable = false;
    useDHCP = false;
    useHostResolvConf = false;
  };

  systemd.network = {
    enable = true;
    networks."50-enp5s0" = {
      matchConfig.Name = "enp5s0";
      networkConfig = {
        DHCP = "ipv4";
        IPv6AcceptRA = true;
      };
      linkConfig.RequiredForOnline = "routable";
    };
  };

  system.stateVersion = "26.05";

  networking.hostName = lib.mkForce "aivm";
}
