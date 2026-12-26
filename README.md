# dotfiles

Unified cross-machine dotfiles for macOS and Linux, managed with [mise](https://mise.jdx.dev/dotfiles.html).

> This repository is **public**. Never commit secrets, tokens, `gh/hosts.yml`, `ssh/config.local`, Tailscale/LAN hostnames, encrypted blobs, or private 1Password vault references. Keep host-local overrides and secrets in `0600` files outside Git.

## Setup

1. Link the bootstrap config:
   ```sh
   mkdir -p ~/.config/mise
   ln -s ~/dotfiles/mise.toml ~/.config/mise/config.toml
   ```
2. Preview and apply targeted file symlinks:
   ```sh
   mise dot diff
   mise dot apply
   ```
3. Install tools:
   ```sh
   mise install
   ```
4. On macOS, install GUI apps and Homebrew formulae:
   ```sh
   brew bundle --file ~/.config/brewfile/Brewfile
   ```

## Layout

- `mise.toml` — shared tools, env defaults, and `[dotfiles]` entries (with OS `variants`).
- `bin/` — Linux helper CLIs (`lab-browser`, `lab-secrets`).
- `config/agents/` — shared agent skills manifest (`cloudflare-skills.{json,md}`), `lab-browser` skill, and browser runner.
- `config/fish/config.fish` — unified interactive shell (macOS + Linux). Login shell stays POSIX-safe (`bash`/`zsh`).
- `config/ghostty/config` — macOS Ghostty config (launches Homebrew Fish).
- `config/git/` — shared Git config and allowed signers (`air.ini` enables Secretive SSH signing on macOS via `includeIf`; `~/.config/git/config.local` stays host-local).
- `config/gh/config.yml` — `gh` preferences (`hosts.yml` stays host-local).
- `config/nvim/` — Neovim config (folded directly into this repo, deployed with `symlink-each`).
- `config/rex/init.lua` — Rex keybindings, `mgr` hook, and optional Linux `secrets` plugin guard.
- `config/rex/secrets/` — standalone Rex Secrets panel (Linux).
- `config/ssh/config` — macOS Secretive `IdentityAgent` (`config.local` stays host-local).
- `config/starship/config.toml` — Starship prompt config.
- `config/zsh/` — temporary macOS fallback until Fish transition is finalized.

## Host-local secrets (untracked, `0600`)

- `~/.config/mise/config.local.toml` — machine-specific tools, settings, and secret references (e.g., 1Password secret refs on macOS; TPM 2.0 `age.key_file`, encrypted env vars, and extra Linux tools on LAB).
- `~/.config/mise/vaults.toml`, `~/.config/mise/recipients.txt`, `~/.config/mise/tpm.txt` — LAB TPM 2.0 vault configuration (kept strictly outside this public repo).
- `~/.config/mise/.env.json` — optional local env file loaded by `mise` when present (skipped silently if absent).
- `~/.config/git/config.local`, `~/.ssh/config.local`, `~/.config/gh/hosts.yml`, `~/.codex/config.toml`, `~/.gemini/config/mcp_config.json`, `~/.config/opencode/opencode.jsonc`, `~/.config/opencode/service.json` — always host-local and never committed.
