#!/usr/bin/env bash

cd "$(dirname "$(realpath "$0")")"
./build.sh export

incus stop aivm
rm -rf aivm.tar.xz
incus export aivm aivm.tar.xz --compression xz

