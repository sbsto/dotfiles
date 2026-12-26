# LAB browser installation

Requires LAB's Google Chrome, Node 22, npm and a systemd user session.

```bash
cd ~/dotfiles/config/agents/browser
npm ci --ignore-scripts --no-audit --no-fund
ln -s ~/dotfiles/bin/lab-browser ~/.local/bin/lab-browser
ln -s ~/dotfiles/config/agents/lab-browser ~/.agents/skills/lab-browser
```

See [usage](../lab-browser/SKILL.md). Chrome uses Playwright's pipe and Chrome sandbox. A transient user service bounds the process tree and removes its private runtime directory. Sessions share the LAB Unix account and network access. Only run trusted scripts.
