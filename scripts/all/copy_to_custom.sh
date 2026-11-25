#!/bin/bash

rm -rf ../linux/nix/*
rm -rf ../win/nix/*
rm -rf ../win_ai_lab/nix/*

# -- all -------------------------------------------------------------------------------------------

cp ./nix/core.nix ../linux/nix/core.nix
#cp ./nix/core.nix ../win/nix/core.nix
cp ./nix/core.nix ../win_ai_lab/nix/core.nix

cp ./nix/autobuild.nix ../linux/nix/
#cp ./nix/autobuild.nix ../win/nix/
cp ./nix/autobuild.nix ../win_ai_lab/nix/

cp ./nix/agents.nix ../linux/nix/
#cp ./nix/agents.nix ../win/nix/
cp ./nix/agents.nix ../win_ai_lab/nix/

# -- win + win_ai_lab ------------------------------------------------------------------------------

#cp ./nix/configuration-base-win-win-ai-lab.nix ../win/nix/
cp ./nix/configuration-base-win-win-ai-lab.nix ../win_ai_lab/nix/

#cp ./nix/agents-win-win-ai-lab.nix ../win/nix/
cp ./nix/agents-win-win-ai-lab.nix ../win_ai_lab/nix/

#cp ./nix/windows-isolation-win-win-ai-lab.nix ../win/nix/
cp ./nix/windows-isolation-win-win-ai-lab.nix ../win_ai_lab/nix/

# -- linux -----------------------------------------------------------------------------------------

cp ./nix/configuration-linux.nix ../linux/nix/configuration.nix
cp ./nix/agents-linux.nix ../linux/nix/

# -- win -------------------------------------------------------------------------------------------

#cp ./nix/configuration-win.nix ../win/nix/configuration.nix

# -- win_ai_lab ------------------------------------------------------------------------------------

cp ./nix/configuration-win-ai-lab.nix ../win_ai_lab/nix/configuration.nix
cp ./nix/gpu-llama-win-ai-lab.nix ../win_ai_lab/nix/

