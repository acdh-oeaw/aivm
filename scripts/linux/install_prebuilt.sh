#!/usr/bin/env bash

set -e

IMG_PATH=/tmp/aivm.tar.xz

echo "downloading"
if [ -f "$IMG_PATH" ]; then
  echo "already existing image at ${IMG_PATH}, using that"
else
  curl -o "$IMG_PATH" https://oeawcloud.oeaw.ac.at/public.php/dav/files/jsjkRarXL6RYtMt
fi

echo "importing"
incus import "$IMG_PATH" aivm

echo "setting up shared folder"
mkdir -p "$HOME"/aivm
incus config device add aivm share disk source="$HOME"/aivm path=/mnt/aivm/

rm "$IMG_PATH"

echo "done. You may start the VM with: 'incus start aivm'"

