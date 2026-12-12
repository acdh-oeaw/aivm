#!/bin/bash

cd "$(dirname "$(realpath "$0")")"

rm -rf ../../nix/linux/*
rm -rf ../../nix/win/*
rm -rf ../../nix/win_ai_lab/*

# -- all -------------------------------------------------------------------------------------------

cp ../../nix/all/core.nix ../../nix/linux/core.nix
cp ../../nix/all/core.nix ../../nix/win/core.nix
cp ../../nix/all/core.nix ../../nix/win_ai_lab/core.nix

cp ../../nix/all/autobuild.nix ../../nix/linux/
cp ../../nix/all/autobuild.nix ../../nix/win/
cp ../../nix/all/autobuild.nix ../../nix/win_ai_lab/

cp ../../nix/all/agents.nix ../../nix/linux/
cp ../../nix/all/agents.nix ../../nix/win/
cp ../../nix/all/agents.nix ../../nix/win_ai_lab/

cp ../../nix/all/agent-skills.nix ../../nix/linux/
cp ../../nix/all/agent-skills.nix ../../nix/win/
cp ../../nix/all/agent-skills.nix ../../nix/win_ai_lab/

cp ../../nix/all/user-separation.nix ../../nix/linux/
cp ../../nix/all/user-separation.nix ../../nix/win/
cp ../../nix/all/user-separation.nix ../../nix/win_ai_lab/

# -- win + win_ai_lab ------------------------------------------------------------------------------

cp ../../nix/all/configuration-base-win-win-ai-lab.nix ../../nix/win/
cp ../../nix/all/configuration-base-win-win-ai-lab.nix ../../nix/win_ai_lab/

cp ../../nix/all/wsl-isolation-win-win-ai-lab.nix ../../nix/win/
cp ../../nix/all/wsl-isolation-win-win-ai-lab.nix ../../nix/win_ai_lab/

cp ../../nix/all/login-win-win-ai-lab.nix ../../nix/win/
cp ../../nix/all/login-win-win-ai-lab.nix ../../nix/win_ai_lab/

# -- linux -----------------------------------------------------------------------------------------

cp ../../nix/all/configuration-linux.nix ../../nix/linux/configuration.nix
cp ../../nix/all/login-linux.nix ../../nix/linux/
echo "incus.nix" > ../../nix/linux/.gitignore

# -- win -------------------------------------------------------------------------------------------

cp ../../nix/all/configuration-win.nix ../../nix/win/configuration.nix

# -- win_ai_lab ------------------------------------------------------------------------------------

cp ../../nix/all/configuration-win-ai-lab.nix ../../nix/win_ai_lab/configuration.nix
cp ../../nix/all/gpu-llama-win-ai-lab.nix ../../nix/win_ai_lab/
cp ../../nix/all/llama-management-skill-win-ai-lab.nix ../../nix/win_ai_lab/

