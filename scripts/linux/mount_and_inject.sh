#!/usr/bin/env bash

cd "$(dirname "$(realpath "$0")")"

BASE_VM="aivm"

echo "injecting share and env vars"
source ../.env
incus config device add "$BASE_VM" share disk source=~/aivm path=/mnt/aivm/
incus exec "$BASE_VM" -- bash -lc "echo 'export DHINFRA_API_KEY=$DHINFRA_API_KEY' >> /home/agent/.profile"
incus exec "$BASE_VM" -- bash -lc "echo 'export ACDH_V100_API_KEY=$ACDH_V100_API_KEY' >> /home/agent/.profile"
incus exec "$BASE_VM" -- bash -lc "echo 'export CLAUDE_CODE_OAUTH_TOKEN=$CLAUDE_CODE_OAUTH_TOKEN' >> /home/agent/.profile"

