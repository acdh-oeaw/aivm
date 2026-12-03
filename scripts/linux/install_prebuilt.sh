#!/usr/bin/env bash

curl -L -o /tmp/aivm.tar.xz https://oeawcloud.oeaw.ac.at/public.php/dav/files/jsjkRarXL6RYtMt
incus import /tmp/aivm.tar.xz aivm
mkdir ~/aivm
incus config device add aivm share disk source=~/aivm path=/mnt/aivm/
rm /tmp/aivm.tar.xz

