if [[ "$(uname -s)" == "Darwin" ]]; then
  alias ls='ls -GF'
  alias ll='ls -lahF'
else
  alias ls='ls -F --color=auto'
  alias ll='ls -lahF --color=auto'
fi

alias c='clear'
alias x='exit'

alias zs='source ~/.zshrc'

alias gaa='git add -A'
alias gcm='git commit -m'
alias gcam='git add -A && git commit -m'
alias gco='git checkout'
alias gcb='git checkout -b'
alias gs='git status'
alias gp='git push'
alias gpl='git pull'
alias gpf='git push --force-with-lease'
alias grc='git rebase --continue'
alias gra='git rebase --abort'
alias gc='git commit'
alias grm='git checkout $(git symbolic-ref refs/remotes/origin/HEAD | sed "s@^refs/remotes/origin/@@") && git pull && git checkout - && git rebase $(git symbolic-ref refs/remotes/origin/HEAD | sed "s@^refs/remotes/origin/@@")'

alias mr='mise run'
alias ms='mise registry | rg'
alias mi='mise install'

alias n='npm' alias nr='npm run'
alias ni='npm install'
alias nt='npm test'
alias nx='npm exec'

alias p='pnpm'
alias pi='pnpm install'
alias pt='pnpm test'
alias px='pnpm dlx'
alias pnpx='pnpm dlx'

alias b='bun'
alias bi='bun install'
alias bt='bun test'
alias bx='bunx'
alias br='bun run'

alias v='nvim'
