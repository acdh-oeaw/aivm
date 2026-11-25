#!/bin/bash

source .env
BASE_VM="aivm"

incus config set "$BASE_VM" environment.CLAUDE_CODE_OAUTH_TOKEN="$CLAUDE_CODE_OAUTH_TOKEN"
incus config set "$BASE_VM" environment.DHINFRA_API_KEY="$DHINFRA_API_KEY"

