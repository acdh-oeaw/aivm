#!/usr/bin/env bash

set -e

curl -o /tmp/aivm.tar.xz https://oeawcloud.oeaw.ac.at/public.php/dav/files/jsjkRarXL6RYtMt
incus import /tmp/aivm.tar.xz aivm
mkdir -p "$HOME"/aivm
incus config device add aivm share disk source="$HOME"/aivm path=/mnt/aivm/
rm /tmp/aivm.tar.xz

