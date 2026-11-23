#!/bin/bash

rm ../linux/nix/*
rm ../win/nix/*
rm ../win_ai_lab/nix/*

cp ./nix/configuration_linux.nix ../linux/nix/
#cp ./nix/configuration_win.nix ../win/nix/
cp ./nix/configuration_win.nix ../win_ai_lab/nix/

cp ./nix/autobuild.nix ../linux/nix/
#cp ./nix/autobuild.nix ../win/nix/
cp ./nix/autobuild.nix ../win_ai_lab/nix/

cp ./nix/agents.nix ../linux/nix/
cp ./nix/agents_linux.nix ../linux/nix/
#cp ./nix/agents.nix ../win/nix/
cp ./nix/agents.nix ../win_ai_lab/nix/
cp ./nix/agents_win_ai_lab.nix ../win_ai_lab/nix/

