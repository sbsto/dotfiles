# dotfiles

Unified cross-machine dotfiles for macOS and Linux, organized as Stow-style trees mirroring `~` and managed with [mise](https://mise.jdx.dev/dotfiles.html) `[dotfile_groups]` (`manifest = "git"`).

> This repository is **public**. Never commit secrets, tokens, `gh/hosts.yml`, `ssh/config.local`, Tailscale/LAN hostnames, encrypted blobs, or private 1Password vault references. Keep host-local overrides and secrets in `0600` files outside Git.

## Setup

1. Bootstrap `mise` config (once per machine):
   ```sh
   mkdir -p ~/.config/mise
   ln -s ~/dotfiles/common/.config/mise/* ~/.config/mise/
   ```
2. Preview and apply tracked symlinks (`common/` + current OS group):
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

Each top-level directory mirrors `~` and is deployed with `mode = "symlink-each"` and `manifest = "git"` (so untracked/ignored files like `node_modules/`, `.claude/`, `.DS_Store`, and `*.local*` are never symlinked).

- `common/` — shared across macOS and Linux:
  - `.config/mise/` — `miserc.toml` (`auto_env = true`), `config.toml` (shared tools & settings), `config.linux.toml`, `config.macos.toml`
  - `.gitconfig` — shared Git config (`~/.config/git/air.ini` and `~/.config/git/config.local` are included if present)
  - `.config/gh/config.yml` — `gh` preferences (`hosts.yml` stays host-local)
  - `.config/fish/config.fish` — unified interactive shell
  - `.config/nvim/` — Neovim config
  - `.config/rex/init.lua` — Rex keybindings, `inko`/`mgr` hook, and optional Linux `secrets` plugin guard
  - `.config/starship/config.toml` — Starship prompt config
- `macos/` — macOS-only:
  - `.config/brewfile/Brewfile`, `.config/ghostty/config`, `.config/git/air.ini`, `.ssh/config`
- `linux/` — Linux-only:
  - `.bashrc` — interactive-only handoff to `mise`-managed Fish (keeps `/bin/bash` as login shell)
  - `.local/bin/{lab-browser,lab-secrets}` — helper CLIs
  - `.local/share/lab-browser/` — Playwright runner (`node_modules/` stays untracked locally)
  - `.agents/cloudflare-skills.{json,md}`, `.agents/skills/lab-browser/` — pinned skills manifest and `lab-browser` skill
  - `.config/rex/secrets/` — standalone Rex Secrets panel

## Host-local secrets (untracked, `0600`)

- `~/.config/mise/config.local.toml` — machine-specific tools, settings, and age-encrypted env vars (local `age` key on macOS; TPM 2.0 `age.key_file`, encrypted env vars, and extra Linux tools on LAB).
- `~/.config/mise/vaults.toml`, `~/.config/mise/recipients.txt`, `~/.config/mise/tpm.txt` — LAB TPM 2.0 vault configuration (strictly outside Git).
- `~/.config/age/` — host-local `age` identity files (`0700` dir, `0600` key; never committed).
- `~/.config/git/config.local`, `~/.config/git/allowed_signers`, `~/.ssh/config.local`, `~/.config/gh/hosts.yml`, `~/.codex/config.toml`, `~/.gemini/config/mcp_config.json`, `~/.config/opencode/opencode.jsonc`, `~/.config/opencode/service.json` — always host-local and never committed.
