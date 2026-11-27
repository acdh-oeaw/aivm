{ pkgs, ... }:

{
  agents.user = "root";

  agents.opencodePackage = pkgs.opencode;

  agents.instructions = ''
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
      'master'. The seperate branch 'agent' should be temporarary and always forked anew from main. 
      Also never modify or push into 'main' yourself; only the human user will pull in the changes 
      from 'agent' themselves.
  '';
}
