# ~/.zshrc

# History
HISTFILE=~/.zsh_history
HISTSIZE=400
SAVEHIST=400

# Prompt
post_prompt='%b%f%k'
prompt_newline=$'\n%{\r%}'

custom_prompt_precmd() {
  setopt localoptions noxtrace nowarncreateglobal
  local space_left path_prompt prompt_space path_display path_newline prompt_prefix slash_color path_color

  if (( ${#PWD} <= ${#HOME} )); then
    path_display=$(print -P '%(2~|%(4~|...|)%3~|)')
    path_newline=''
    prompt_space=' '
  else
    space_left=$(( COLUMNS - 2 ))
    path_display=$(print -P "%(2~|%${space_left}<...<%~|)")
    path_newline=$prompt_newline
    prompt_space=''
    prompt_prefix='%F{#FFFFFF}╰─ '
  fi

  if [[ -z $path_display ]]; then
    prompt_space=''
    path_newline=''
    prompt_prefix=''
    path_prompt=''
  else
    if [[ -n $path_newline ]]; then
      path_display="╭─ ${path_display}"
    fi
    path_display=${path_display//\%/%%}
    slash_color='%F{#ff6fae}'
    path_color='%F{#FFFFFF}'
    path_display=${path_display//\//${slash_color}/${path_color}}
    path_display="%F{#FFFFFF}${path_display}"
    path_prompt="%B${path_display}${path_newline}%F{#FFFFFF}"
  fi

  PS1="$path_prompt${prompt_space}${prompt_prefix}%F{#FFFFFF}%n%f%F{#ff6fae}@%m%f %F{#FFFFFF}>%f $post_prompt"
  PS2="$path_prompt${prompt_space}${prompt_prefix}%_> $post_prompt"
  PS3="$path_prompt${prompt_space}${prompt_prefix}?# $post_prompt"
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
