# Cloudflare skills on LAB

Codex, OpenCode and Antigravity share the user directory `~/.agents/skills`. The adjacent JSON file pins Cloudflare’s repository and records the approved skill names. Each value is the SHA-256 of the sorted concatenation of each relative file path in UTF-8, a NUL byte and the file’s binary SHA-256 digest.

For a fresh install, run from this directory with the Codex skill installer available.

```bash
manifest=cloudflare-skills.json
mapfile -t paths < <(jq -r '.skills | keys[] | "skills/" + .' "$manifest")
python3 ~/.codex/skills/.system/skill-installer/scripts/install-skill-from-github.py \
  --repo cloudflare/skills --ref "$(jq -r .commit "$manifest")" \
  --dest "$HOME/.agents/skills" --path "${paths[@]}"
```

Review upstream changes before updating the pin and digests. Keep local edits intact. The LAB snapshot excludes the Turnstile helper scripts and the Next.js workflow that requests another skill installation. No plugin, MCP server, login or global instruction edits are needed for skill discovery. Keep credentials outside this repository.
