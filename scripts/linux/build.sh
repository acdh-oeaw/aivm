#!/usr/bin/env bash

cd "$(dirname "$(realpath "$0")")"
./copy_to_custom.sh

BASE_VM="aivm"

# The repository /etc/nixos is fetched from on every boot: the URL of the
# nix/linux submodule.
UPDATE_REPO=$(git -C ../.. config -f .gitmodules --get submodule.nix/linux.url) || {
    echo "ERROR: could not read submodule.nix/linux.url from .gitmodules" >&2
    exit 1
}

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
source ../.env
incus file pull "$BASE_VM"/etc/nixos/configuration.nix ../../nix/original/linux/
incus file pull "$BASE_VM"/etc/nixos/incus.nix ../../nix/original/linux/
incus file push ../../nix/linux/* "$BASE_VM"/etc/nixos/
incus exec "$BASE_VM" -- bash -lc 'nixos-rebuild switch'
incus exec "$BASE_VM" -- bash -lc "cd /etc/nixos/ && git init -b main && git remote add origin ${UPDATE_REPO} && git fetch origin main && git reset origin/main"
if [ "$1" != "export" ]; then
  echo "injecting share and env vars"
  incus config device add "$BASE_VM" share disk source=~/aivm path=/mnt/aivm/
  incus exec "$BASE_VM" -- bash -lc "echo 'export DHINFRA_API_KEY=$DHINFRA_API_KEY' >> /home/agent/.profile"
  incus exec "$BASE_VM" -- bash -lc "echo 'export CLAUDE_CODE_OAUTH_TOKEN=$CLAUDE_CODE_OAUTH_TOKEN' >> /home/agent/.profile"
fi

