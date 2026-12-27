# Hand interactive TTY shells off to Homebrew Fish while keeping /bin/zsh
# as the login shell (zero sudo; scripts, SSH commands, and agents unaffected).
if [[ -o interactive && -t 0 && -t 1 && -z ${ZSH_EXECUTION_STRING:-} ]]; then
  _fish_bin="/opt/homebrew/bin/fish"
  _parent_comm="$(command ps -o comm= -p "$PPID" 2>/dev/null)"
  _parent_comm="${_parent_comm##*/}"
  _parent_comm="${_parent_comm//[[:space:]]/}"
  _parent_comm="${_parent_comm#-}"
  if [[ $_parent_comm != fish && -x $_fish_bin ]]; then
    if [[ -o login ]]; then
      exec "$_fish_bin" -l
    else
      exec "$_fish_bin"
    fi
  fi
  unset _fish_bin _parent_comm
fi

export PATH="/opt/homebrew/opt/libpq/bin:$PATH"
export STARSHIP_CONFIG=$HOME/.config/starship/config.toml
export EDITOR=nvim
export VISUAL=nvim
export SSH_AUTH_SOCK=$HOME/Library/Containers/com.maxgoedjen.Secretive.SecretAgent/Data/socket.ssh

plugins_file="${ZDOTDIR:-$HOME}/.config/zsh/plugins.txt"
static_file="${ZDOTDIR:-$HOME}/.config/zsh/plugins.zsh"

[[ -f "$plugins_file" ]] || touch "$plugins_file"

fpath=(${ZDOTDIR:-$HOME}/.config/zsh/antidote/functions $fpath)
autoload -Uz antidote
autoload -Uz compinit && compinit
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'

if [[ ! "$static_file" -nt "$plugins_file" ]]; then
  antidote bundle < "$plugins_file" >| "$static_file"
fi

source "$static_file"

for config_file in "${ZDOTDIR:-$HOME}/.config/zsh/"*.zsh; do
  if [[ "$config_file" != "$plugins_file" && "$config_file" != "$static_file" ]]; then
    source "$config_file"
  fi
done

eval "$(/opt/homebrew/bin/brew shellenv)"
eval "$(~/.local/bin/mise activate zsh)"
eval "$(starship init zsh)"
eval "$(opam env)"
eval "$(zoxide init zsh)"


# Added by Antigravity CLI installer
export PATH="$HOME/.local/bin:$PATH"
