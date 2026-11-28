#!/bin/bash

cd "$(dirname "$(realpath "$0")")"
../all/copy_to_custom.sh

BASE_VM="aivm"

incus stop "$BASE_VM" 2> /dev/null
incus delete "$BASE_VM" 2> /dev/null

incus init images:nixos/26.05 "$BASE_VM" --vm \
  --config limits.cpu=4 \
  --config limits.memory=8GiB \
  --device root,size=100GiB \
  --config security.secureboot=false
# Maps the host user (presumed uid/gid 1000) to the guest's "agent" (also 1000,
# see nix/all/user-separation.nix) for virtiofs-shared disk devices, i.e. just
# /mnt/aivm below. Root still reads/writes it fine regardless (root ignores
# file permissions outright); this is what gives agent, not just root, access.
#incus config set "$BASE_VM" raw.idmap $'uid 1000 1000\ngid 1000 1000'

echo "Starting and configuring VM"
incus start "$BASE_VM"
until incus exec "$BASE_VM" -- bash -lc 'systemctl is-active --quiet dbus.service' 2>/dev/null; do sleep 1; done
incus exec "$BASE_VM" -- timedatectl set-timezone "$(timedatectl show -p Timezone --value)"
mkdir ~/aivm
incus config device add "$BASE_VM" share disk source=~/aivm path=/mnt/aivm/ 2> /dev/null
source ../.env
incus config set "$BASE_VM" environment.CLAUDE_CODE_OAUTH_TOKEN="$CLAUDE_CODE_OAUTH_TOKEN"
incus config set "$BASE_VM" environment.DHINFRA_API_KEY="$DHINFRA_API_KEY"
incus file pull "$BASE_VM"/etc/nixos/configuration.nix ../../nix/original/configuration_incus.nix
incus file push ../../nix/linux/* "$BASE_VM"/etc/nixos/
incus exec "$BASE_VM" -- bash -lc 'nixos-rebuild switch'

# Agent configuration: ../../configs is a mirror of /home/agent (see AGENTS.md), copied
# in as a whole. Staged in /root first, since `incus file push -r` pushes the directory
# itself rather than its content. Runs after the rebuild above, which is what creates
# the user and its home directory.
echo "Copying the agent configuration into /home/agent"
incus exec "$BASE_VM" -- rm -rf /root/configs
incus file push -r -p ../../configs "$BASE_VM"/root/
# chown with -h, never without: the home directory already holds root-owned symlinks
# into /mnt/aivm (nix/all/agents.nix), i.e. into the user's real files on the host, and
# those links are to be changed, not followed. chmod -R skips symlinks by itself.
# .gitkeep: how configs/ marks folders that are meant to be created empty, since git
# cannot track an empty folder.
incus exec "$BASE_VM" -- bash -lc '
  set -e
  cp -a /root/configs/. /home/agent/
  rm -rf /root/configs
  find /home/agent -name .gitkeep -delete
  chown -Rh agent:users /home/agent
  chmod -R u+rwX,go-rwx /home/agent
' || { echo "ERROR: copying the agent configuration failed; leaving the VM running." >&2; exit 1; }

incus stop "$BASE_VM"

