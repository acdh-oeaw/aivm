#!/usr/bin/env bash

IMG_PATH=/tmp/aivm-img.tar.gz

set -e

echo "downloading"
if [ -f "$IMG_PATH" ]; then
  echo "already existing image at ${IMG_PATH}, using that"
else
  curl -o "$IMG_PATH" https://oeawcloud.oeaw.ac.at/public.php/dav/files/AzNM3TAAYXrt7yx
fi

echo "importing"

set +e

incus image delete aivm-img 2> /dev/null

set -e

incus image import "$IMG_PATH" --alias aivm-img
sleep 10
incus init aivm-img aivm --vm \
  --config limits.cpu=4 \
  --config limits.memory=8GiB \
  --device root,size=100GiB \
  --config security.secureboot=false

echo "setting up shared folder"
mkdir -p "$HOME"/aivm
incus config device add aivm share disk source="$HOME"/aivm path=/mnt/aivm/

rm "$IMG_PATH"

echo "done. You may start the VM with: 'incus start aivm'"

