#!/bin/bash

cd "$(dirname "$(realpath "$0")")"
./copy_to_custom.sh

BASE_VM="aivm"
incus file push ../../nix/linux/* "$BASE_VM"/etc/nixos/
incus exec "$BASE_VM" -- bash -lc 'nixos-rebuild switch'

