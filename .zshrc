# ~/.zshrc

# History
HISTFILE=~/.zsh_history
HISTSIZE=400
SAVEHIST=400

# Prompt
PROMPT_PRESET='compact'
source ~/.zsh_prompt

# Enable command auto-correction
setopt correct

# Enable autocompletion
autoload -Uz compinit
compinit

# Load custom aliases
[ -f ~/.zsh_aliases ] && source ~/.zsh_aliases

# Plugins
source ~/.zsh/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
