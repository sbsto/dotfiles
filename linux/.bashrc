# Interactive-only handoff to mise-managed Fish (keeps /bin/bash as login shell).
case $- in
    *i*) ;;
      *) return;;
esac

if [[ $- == *i* && -t 0 && -t 1 && -z ${BASH_EXECUTION_STRING:-} ]]; then
    _parent_comm=""
    [[ -r /proc/$PPID/comm ]] && IFS= read -r _parent_comm < "/proc/$PPID/comm"
    _fish_bin="$HOME/.local/share/mise/installs/fish/latest/fish"
    if [[ $_parent_comm != fish && -x $_fish_bin ]]; then
        shopt -q login_shell && exec "$_fish_bin" -l || exec "$_fish_bin"
    fi
    unset _parent_comm _fish_bin
fi

# Minimal fallback when explicitly running bash inside Fish.
case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) [ -d "$HOME/.local/bin" ] && PATH="$HOME/.local/bin:$PATH" ;;
esac
[ -x "$HOME/.local/bin/mise" ] && eval "$("$HOME/.local/bin/mise" activate bash)"
