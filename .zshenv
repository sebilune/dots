# Path
export PATH="$HOME/.local/bin:$PATH"

# Editor
export EDITOR=vim

# Locale
export LC_ALL=en_US.UTF-8
export LANG=en_US.UTF-8

# Telemetry
export DO_NOT_TRACK=true
export GH_TELEMETRY=false

# Bun
export PATH="/home/me/.bun/bin:$PATH"

# Zoxide
eval "$(zoxide init zsh)"

# Fzf
eval "$(fzf --zsh)"

# Nvm
source /usr/share/nvm/init-nvm.sh
