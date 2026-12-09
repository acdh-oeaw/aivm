#!/usr/bin/env bash

cd "$(dirname "$(realpath "$0")")"
./build.sh
./export.sh

