#!/usr/bin/env bash

set -eu

GREEN="\e[1;32m"
RESET="\e[0m"

# Update system and upgrade packages
echo -e "[i]${GREEN} Updating system packages:${RESET}\n"
sudo pacman -Syu --noconfirm

# System packages
PACKAGES=(
  # Core
  base-devel
  curl
  git
  util-linux
  rsync
  ffmpeg
  man-db
  man-pages
  zip
  unzip
  unrar

  # System
  ufw
  zram-generator

  # Dev
  vim
  eza
  zoxide
  zsh
  bat
  neovim
  tmux
  fzf
  btop
  nvm
  bun
  github-cli

  # VM
  qemu-desktop
  libvirt
  dnsmasq

  # Apps
  kitty
  mpv
  pavucontrol
  virt-manager
  zed

  # Gaming
  steam-devices

  # Misc
  fastfetch
  adw-gtk-theme
  breeze-cursors
  flatpak
)

echo -e "\n[i]${GREEN} Installing system packages (pacman):${RESET}\n"
sudo pacman -S --needed --noconfirm "${PACKAGES[@]}"

# Clone repo if running script standalone
DOTS_DIR="${DOTS_DIR:-$HOME/Code/Repos/dots}"
REPO_URL="https://github.com/sebilune/dots.git"

if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ] && [ -f "$(dirname "${BASH_SOURCE[0]}")/.tmux.conf" ]; then
  cd "$(dirname "${BASH_SOURCE[0]}")"
  DOTS_DIR="$(pwd)"
elif [ -f "./.tmux.conf" ] && [ -d "./.git" ]; then
  DOTS_DIR="$(pwd)"
elif [ -d "$DOTS_DIR/.git" ]; then
  cd "$DOTS_DIR"
else
  echo -e "\n[i]${GREEN} Cloning repository:${RESET}\n"
  mkdir -p "$(dirname "$DOTS_DIR")"
  git clone "$REPO_URL" "$DOTS_DIR"
  cd "$DOTS_DIR"
fi

# Node.js via nvm
echo -e "\n[i]${GREEN} Installing Node.js via nvm:${RESET}\n"
export NVM_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/nvm"
source /usr/share/nvm/init-nvm.sh
nvm install --lts

# Bun packages
echo -e "\n[i]${GREEN} Installing user packages (bun):${RESET}\n"
bun install -g vite npm-check-updates wrangler

# Firewall
echo -e "\n[i]${GREEN} Setting up firewall:${RESET}\n"
sudo ufw allow ssh
sudo ufw --force enable
sudo systemctl enable --now ufw
sudo ufw reload

# Services
echo -e "\n[i]${GREEN} Enabling required services:${RESET}\n"
sudo systemctl enable --now libvirtd

# Groups
echo -e "\n[i]${GREEN} Adding user to required groups:${RESET}\n"
sudo usermod -aG libvirt "$USER"

# Flatpak
echo -e "\n[i]${GREEN} Setting up Flathub:${RESET}\n"
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo

echo -e "\n[i]${GREEN} Installing Flatpaks:${RESET}\n"
FLATPAKS=(
  # Need
  io.github.kolunmi.Bazaar
  com.github.tchx84.Flatseal
  org.gtk.Gtk3theme.adw-gtk3-dark
  io.github.ungoogled_software.ungoogled_chromium
  eu.betterbird.Betterbird

  # Extra
  com.transmissionbt.Transmission
  org.torproject.torbrowser-launcher
  com.notesnook.Notesnook
  com.dec05eba.gpu_screen_recorder

  # Gaming
  com.usebottles.bottles
  org.vinegarhq.Sober
  com.valvesoftware.Steam
)
flatpak install -y flathub "${FLATPAKS[@]}"

# Default shell
echo -e "\n[i]${GREEN} Setting default shell:${RESET}\n"
sudo usermod -s "$(command -v zsh)" "$USER"
echo "usermod: shell is $(getent passwd "$USER" | cut -d: -f7)"

# Shell plugins
if [ ! -d "$HOME/.zsh/zsh-syntax-highlighting" ]; then
  echo -e "\n[i]${GREEN} Installing shell plugins:${RESET}\n"
  mkdir -p "$HOME/.zsh"
  git clone https://github.com/zsh-users/zsh-syntax-highlighting.git \
    "$HOME/.zsh/zsh-syntax-highlighting"
fi

echo -e "\n[i]${GREEN} Finalizing:${RESET}\n"

# Copy assets
mkdir -p "$HOME/.local/share/fastfetch/images"
cp -v assets/fastfetch/ff.txt "$HOME/.local/share/fastfetch/images/ff.txt"

# Copy dotfiles
cp -vrt "$HOME" .tmux.conf .zsh* .config .gitconfig

# Make nvm available in Zsh
if ! grep -qxF 'source /usr/share/nvm/init-nvm.sh' "$HOME/.zshrc"; then
  printf '\nsource /usr/share/nvm/init-nvm.sh\n' >> "$HOME/.zshrc"
fi

# Copy scripts
mkdir -p "$HOME/Code/Scripts"
cp -vt "$HOME/Code/Scripts" ./scripts/*

# Symlink update-arch.sh copy to ~/.local/bin/update
mkdir -p $HOME/.local/bin/
if [ ! -L "$HOME/.local/bin/update" ]; then
  ln -sf $HOME/Code/Scripts/update-arch.sh $HOME/.local/bin/update
fi

# Cleanup
rm -f "$HOME"/.bash* "$HOME"/.profile

echo -e "\n[i]${GREEN} Done.${RESET}"
