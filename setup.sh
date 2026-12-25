#!/usr/bin/env bash

set -eu

GREEN="\e[1;32m"
RESET="\e[0m"

# Just in case removals (Ubuntu-based systems)

# snap
if dpkg-query -W -f='${db:Status-Status}' snapd 2>/dev/null | grep -q '^installed$'; then
  echo -e "[i]${GREEN} Removing snap(d):${RESET}\n"
  sudo apt purge snapd -y
fi
sudo apt-mark hold snapd

# ubuntu-insights
if dpkg-query -W -f='${db:Status-Status}' ubuntu-insights 2>/dev/null | grep -q '^installed$'; then
  echo -e "[i]${GREEN} Removing ubuntu-insights (telemetry):${RESET}\n"
  sudo apt purge ubuntu-insights -y
fi
sudo apt-mark hold ubuntu-insights

# popularity-contest
if dpkg-query -W -f='${db:Status-Status}' popularity-contest 2>/dev/null | grep -q '^installed$'; then
  echo -e "[i]${GREEN} Removing popularity-contest (telemetry):${RESET}\n"
  sudo apt purge popularity-contest -y
fi
sudo apt-mark hold popularity-contest

# Update
echo -e "[i]${GREEN} Updating system packages:${RESET}\n"
sudo apt update
sudo apt upgrade -y
sudo apt autoremove -y

# System packages
PACKAGES=(
  # Core
  build-essential
  curl
  git
  util-linux
  rsync
  ffmpeg
  man
  zip
  unzip
  unrar

  # System
  ufw
  zram

  # Shell
  eza
  zoxide
  zsh
  bat

  # Dev
  vim
  tmux
  fzf
  btop

  # Misc
  fastfetch
)

echo -e "\n[i]${GREEN} Installing user packages (apt):${RESET}\n"
sudo apt install -y "${PACKAGES[@]}"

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

# Brew
if ! command -v brew >/dev/null 2>&1 && [ ! -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
  echo -e "\n[i]${GREEN} Installing brew:${RESET}\n"
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
echo -e "\n[i]${GREEN} Installing user packages (brew):${RESET}\n"
eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
brew install -y nvm bun gh neovim

# Node
echo -e "\n[i]${GREEN} Installing node:${RESET}\n"
export NVM_DIR="$HOME/.nvm"
[ -s "/home/linuxbrew/.linuxbrew/opt/nvm/nvm.sh" ] && \. "/home/linuxbrew/.linuxbrew/opt/nvm/nvm.sh"
nvm install --lts

# Bun packages
echo -e "\n[i]${GREEN} Installing user packages (bun):${RESET}\n"
bun install -g vite npm-check-updates wrangler

# Firewall
echo -e "\n[i]${GREEN} Setting up firewall:${RESET}\n"
sudo ufw --force enable
sudo systemctl enable --now ufw
sudo ufw allow ssh
sudo ufw reload

# Default shell
echo -e "\n[i]${GREEN} Setting default shell:${RESET}\n"
sudo usermod -s "$(which zsh)" "$USER" && echo "usermod: shell is $(getent passwd "$USER" | cut -d: -f7)"

# Shell plugins
if [ ! -d "$HOME/.zsh/zsh-syntax-highlighting" ]; then
  echo -e "\n[i]${GREEN} Installing shell plugins:${RESET}\n"
  git clone https://github.com/zsh-users/zsh-syntax-highlighting.git "$HOME/.zsh/zsh-syntax-highlighting"
fi

echo -e "\n[i]${GREEN} Finalizing:${RESET}\n"

# Copy assets
mkdir -p "$HOME/.local/share/fastfetch/images"
cp -v assets/fastfetch/ff.txt "$HOME/.local/share/fastfetch/images/ff.txt"

# Copy dots
cp -vrt $HOME .tmux.conf .zsh* .config .gitconfig

# Copy scripts
mkdir -p $HOME/Code/Scripts
cp -vt $HOME/Code/Scripts ./scripts/*

# Symlink update.sh copy to ~/.local/bin/update
mkdir -p $HOME/.local/bin/
if [ ! -L "$HOME/.local/bin/update" ]; then
  ln -sf $HOME/Code/Scripts/update.sh $HOME/.local/bin/update
fi

# Cleanup
rm -f "$HOME"/.bash* "$HOME"/.profile

echo -e "\n[i]${GREEN} Done.${RESET}"
