# ~/.zshrc

# History
HISTFILE=~/.zsh_history
HISTSIZE=400
SAVEHIST=400

# Prompt
base_prompt='%K{#FFFFFF}%F{#000000} %n%F{#B568F2}@%F{#000000}%m %k%f'
base_prompt_no_color=' %n@%m '
prompt_gap=' '
post_prompt='%b%f%k'
prompt_newline=$'\n%{\r%}'

custom_prompt_precmd() {
  setopt localoptions noxtrace nowarncreateglobal
  local base_prompt_expanded_no_color space_left path_prompt prompt_space path_display path_newline

  base_prompt_expanded_no_color=$(print -P "$base_prompt_no_color")
  if (( ${#PWD} <= ${#HOME} )); then
    path_display=$(print -P '%(4~|...|)%3~')
    path_newline=''
    prompt_space=' '
  else
    space_left=$(( COLUMNS - ${#base_prompt_expanded_no_color} - ${#prompt_gap} - 2 ))
    path_display=$(print -P "%${space_left}<...<%~")
    path_newline=$prompt_newline
    prompt_space=''
  fi

  path_display=${path_display//\%/%%}
  if [[ "$path_display" == '~'* ]]; then
    path_display=${path_display/#\~/%F{#B568F2}~%F{#FFFFFF}}
  else
    path_display="%F{#FFFFFF}${path_display}"
  fi
  path_prompt="%B${path_display}${path_newline}%F{#FFFFFF}"

  PS1="$base_prompt$prompt_gap$path_prompt${prompt_space}%# $post_prompt"
  PS2="$base_prompt$prompt_gap$path_prompt${prompt_space}%_> $post_prompt"
  PS3="$base_prompt$prompt_gap$path_prompt${prompt_space}?# $post_prompt"
}

autoload -Uz add-zsh-hook
add-zsh-hook precmd custom_prompt_precmd

# Enable command auto-correction
setopt correct

# Enable autocompletion
autoload -Uz compinit
compinit

# Load custom aliases
[ -f ~/.zsh_aliases ] && source ~/.zsh_aliases

# Plugins
source ~/.zsh/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
