#!/usr/bin/env bash

set -eu

log_info() {
  local green=$'\033[1;32m'
  local reset=$'\033[0m'
  printf "\n[i]%s %s%s\n\n" "$green" "$1" "$reset"
}

link_or_copy() {
  local source="$1"
  local destination="$2"

  if [ -d "$source" ] && [ ! -L "$source" ]; then
    mkdir -p "$destination"
    if [ "$install_mode" = "1" ]; then
      cp -a "$source"/. "$destination"/
    else
      local child
      for child in "$source"/* "$source"/.[!.]* "$source"/..?*; do
        [ -e "$child" ] || continue
        link_or_copy "$child" "$destination/$(basename "$child")"
      done
    fi
  elif [ "$install_mode" = "1" ]; then
    if [ -L "$destination" ]; then
      rm -f "$destination"
    fi
    cp -a "$source" "$destination"
  else
    ln -sfnT "$source" "$destination"
  fi
}

# Update system and upgrade packages
log_info "Updating system packages:"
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
  noto-fonts-cjk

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
  alsa-utils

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

log_info "Installing system packages (pacman):"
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
  log_info "Cloning repository:"
  mkdir -p "$(dirname "$DOTS_DIR")"
  git clone "$REPO_URL" "$DOTS_DIR"
  cd "$DOTS_DIR"
fi

# Node.js via nvm
log_info "Installing Node.js via nvm:"
export NVM_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/nvm"
source /usr/share/nvm/init-nvm.sh
nvm install --lts

# Bun packages
log_info "Installing user packages (bun):"
bun install -g vite npm-check-updates wrangler

# Firewall
log_info "Setting up firewall:"
sudo ufw allow ssh
sudo ufw --force enable
sudo systemctl enable --now ufw
sudo ufw reload

# Services
log_info "Enabling required services:"
sudo systemctl enable --now libvirtd

# Groups
log_info "Adding user to required groups:"
sudo usermod -aG libvirt "$USER"

# Flatpak
log_info "Setting up Flathub:"
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo

log_info "Installing Flatpaks:"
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
log_info "Setting default shell:"
sudo usermod -s "$(command -v zsh)" "$USER"
echo "usermod: shell is $(getent passwd "$USER" | cut -d: -f7)"

# Shell plugins
if [ ! -d "$HOME/.zsh/zsh-syntax-highlighting" ]; then
  log_info "Installing shell plugins:"
  mkdir -p "$HOME/.zsh"
  git clone https://github.com/zsh-users/zsh-syntax-highlighting.git \
    "$HOME/.zsh/zsh-syntax-highlighting"
fi

log_info "Finalizing:"

# Choose how dotfiles, scripts, and assets are installed
log_info "Install as symlinks to this repo or copies?"
printf '  * 0: Symlink (default)\n'
printf '  * 1: Copy\n'
read -r -p 'Select: ' install_mode
install_mode="${install_mode:-0}"
case "$install_mode" in
  0|1) ;;
  *) echo "Invalid selection: choose 0 or 1." >&2; exit 1 ;;
esac

# Install assets
mkdir -p "$HOME/.local/share/fastfetch/images"
link_or_copy "$DOTS_DIR/assets/fastfetch/ff.txt" "$HOME/.local/share/fastfetch/images/ff.txt"

# Install dots
for item in .tmux.conf .zsh* .config .gitconfig; do
  [ -e "$item" ] || continue
  link_or_copy "$DOTS_DIR/$item" "$HOME/$item"
done

# Install scripts (~/Code/Scripts)
mkdir -p "$HOME/Code/Scripts"
for item in "$DOTS_DIR"/scripts/*; do
  [ -e "$item" ] || continue
  link_or_copy "$item" "$HOME/Code/Scripts/$(basename "$item")"
done

# Install the update command (~/.local/bin)
mkdir -p "$HOME/.local/bin"
if [ "$install_mode" = "1" ]; then
  rm -f "$HOME/.local/bin/update"
  cp -f "$DOTS_DIR/scripts/update.sh" "$HOME/.local/bin/update"
else
  ln -sfnT "$DOTS_DIR/scripts/update.sh" "$HOME/.local/bin/update"
fi

# Cleanup
rm -f "$HOME"/.bash* "$HOME"/.profile

log_info "Done."
