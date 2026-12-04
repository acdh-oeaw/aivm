#!/bin/bash

cd "$(dirname "$(realpath "$0")")"
./copy_to_custom.sh

BASE_VM="aivm"
UPDATE_REPO="https://github.com/acdh-oeaw/aivm-nix-linux.git"

incus stop "$BASE_VM" 2> /dev/null
incus delete "$BASE_VM" 2> /dev/null

incus init images:nixos/26.05 "$BASE_VM" --vm \
  --config limits.cpu=4 \
  --config limits.memory=8GiB \
  --device root,size=100GiB \
  --config security.secureboot=false

echo "Starting and configuring VM"
incus start "$BASE_VM"
until incus exec "$BASE_VM" -- bash -lc 'systemctl is-active --quiet dbus.service' 2>/dev/null; do sleep 1; done
incus exec "$BASE_VM" -- timedatectl set-timezone "$(timedatectl show -p Timezone --value)"
mkdir -p ~/aivm
incus config device add "$BASE_VM" share disk source=~/aivm path=/mnt/aivm/
source ../.env
incus file pull "$BASE_VM"/etc/nixos/configuration.nix ../../nix/original/linux/
incus file pull "$BASE_VM"/etc/nixos/incus.nix ../../nix/original/linux/
incus file push ../../nix/linux/* "$BASE_VM"/etc/nixos/
incus exec "$BASE_VM" -- bash -lc 'nixos-rebuild switch'
# Auto update (nix/all/autobuild.nix: git pull on every boot). The reset (without
# --hard) points main at origin/main but leaves the pushed files as they are: whatever
# differs from UPDATE_REPO shows up as a local change. Without it, main has no commits
# and every file is untracked, and git pull refuses to overwrite untracked files even
# when identical, so no boot would ever rebuild.
incus exec "$BASE_VM" -- bash -lc "cd /etc/nixos/ && git init -b main && git remote add origin ${UPDATE_REPO} && git fetch origin main && git reset origin/main"
incus exec "$BASE_VM" -- bash -lc "echo 'export DHINFRA_API_KEY=$DHINFRA_API_KEY' >> /home/agent/.profile"
incus exec "$BASE_VM" -- bash -lc "echo 'export CLAUDE_CODE_OAUTH_TOKEN=$CLAUDE_CODE_OAUTH_TOKEN' >> /home/agent/.profile"

