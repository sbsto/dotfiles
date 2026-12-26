# LAB browser installation

Requires LAB's Google Chrome, Node 22, npm and a systemd user session.

```bash
cd ~/dotfiles/linux/.local/share/lab-browser
npm ci --ignore-scripts --no-audit --no-fund
mise dot apply
```

See [usage](../../.agents/skills/lab-browser/SKILL.md). Chrome uses Playwright's pipe and Chrome sandbox. A transient user service bounds the process tree and removes its private runtime directory. Sessions share the LAB Unix account and network access. Only run trusted scripts.
