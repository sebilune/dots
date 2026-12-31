#!/usr/bin/env bash

set -eu

log_info() {
  local green=$'\033[1;32m'
  local reset=$'\033[0m'
  printf "\n[i]%s %s%s\n\n" "$green" "$1" "$reset"
}

log_info "Updating system packages:"

sudo pacman -Syu --noconfirm

log_info "Updating user packages:"

sudo flatpak update --system -y
bun update -g

log_info "Done."
