#!/usr/bin/env bash

cd "$(dirname "$(realpath "$0")")"
incus stop aivm 2> /dev/null
rm -rf aivm.tar.xz
incus image delete aivm-img
incus publish aivm --alias aivm-img
incus image export aivm-img aivm-img

