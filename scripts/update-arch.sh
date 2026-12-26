#!/usr/bin/env bash

set -eu

GREEN="\e[1;32m"
RESET="\e[0m"

echo -e "[i]${GREEN} Updating system packages:${RESET}\n"

sudo pacman -Syu

echo -e "\n[i]${GREEN} Updating user packages:${RESET}\n"

sudo flatpak update --system -y
bun update -g

echo -e "\n[i]${GREEN} Finalizing with arch-update:${RESET}\n"

sudo arch-update

echo -e "\n[i]${GREEN} Done.${RESET}"
