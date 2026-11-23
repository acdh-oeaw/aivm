#!/bin/bash

rm ../linux/nix/*
rm ../win/nix/*
rm ../win_ai_lab/nix/*

cp ./nix/configuration-linux.nix ../linux/nix/configuration.nix
#cp ./nix/configuration-win.nix ../win/nix/configuration.nix
cp ./nix/configuration-win-ai-lab.nix ../win_ai_lab/nix/configuration.nix

cp ./nix/autobuild.nix ../linux/nix/
#cp ./nix/autobuild.nix ../win/nix/
cp ./nix/autobuild.nix ../win_ai_lab/nix/

cp ./nix/agents.nix ../linux/nix/
cp ./nix/agents-linux.nix ../linux/nix/
#cp ./nix/agents.nix ../win/nix/
cp ./nix/agents.nix ../win_ai_lab/nix/
cp ./nix/agents-win-ai-lab.nix ../win_ai_lab/nix/

