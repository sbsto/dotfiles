# Unified Fish configuration (macOS + Linux)
set -g fish_greeting

set -gx STARSHIP_CONFIG "$HOME/.config/starship/config.toml"
set -gx EDITOR nvim
set -gx VISUAL nvim

# OS-specific environment
switch (uname)
    case Darwin
        if test -x /opt/homebrew/bin/brew
            /opt/homebrew/bin/brew shellenv fish | source
        end
        if test -d /opt/homebrew/opt/libpq/bin
            fish_add_path -g /opt/homebrew/opt/libpq/bin
        end
        set -l secretive_sock "$HOME/Library/Containers/com.maxgoedjen.Secretive.SecretAgent/Data/socket.ssh"
        if test -S "$secretive_sock"
            set -gx SSH_AUTH_SOCK "$secretive_sock"
        end
        alias ls 'ls -GF'
        alias ll 'ls -lahF'
    case Linux
        alias ls 'ls -F --color=auto'
        alias ll 'ls -lahF --color=auto'
end

if test -d "$HOME/.local/bin"
    fish_add_path -g "$HOME/.local/bin"
end

if status is-interactive
    if command -q opam; and test -d "$HOME/.opam"
        opam env --shell=fish | source
    end

    if command -q mise
        mise activate fish | source
    end

    if command -q starship
        starship init fish | source
    end

    if command -q zoxide
        zoxide init fish | source
    end
end

# General
alias c 'clear'
alias x 'exit'
alias fs 'source ~/.config/fish/config.fish'
alias v 'nvim'

# Git
alias gaa 'git add -A'
alias gc 'git commit'
alias gcm 'git commit -m'
alias gcam 'git add -A && git commit -m'
alias gco 'git checkout'
alias gcb 'git checkout -b'
alias gs 'git status'
alias gp 'git push'
alias gpl 'git pull'
alias gpf 'git push --force-with-lease'
alias grc 'git rebase --continue'
alias gra 'git rebase --abort'

function grm --description 'Update default branch and rebase previous branch onto it'
    set -l base (git symbolic-ref --quiet refs/remotes/origin/HEAD | string replace 'refs/remotes/origin/' '')
    if test -z "$base"
        set base main
    end
    git checkout $base && git pull && git checkout - && git rebase $base
end

# mise
alias mr 'mise run'
alias ms 'mise registry | rg'
alias mi 'mise install'

# npm
alias n 'npm'
alias nr 'npm run'
alias ni 'npm install'
alias nt 'npm test'
alias nx 'npm exec'

# pnpm
alias p 'pnpm'
alias pi 'pnpm install'
alias pt 'pnpm test'
alias px 'pnpm dlx'
alias pnpx 'pnpm dlx'

# bun
alias b 'bun'
alias bi 'bun install'
alias bt 'bun test'
alias bx 'bunx'
alias br 'bun run'
