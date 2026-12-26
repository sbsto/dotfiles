# Secrets session boot-restore (staged template)

This directory includes an opt-in helper to recreate the standalone Rex **Secrets**
session automatically after a LAB reboot without touching `mgr.service`.

It is staged only — nothing is enabled by default.

## Enable (when ready)

```sh
chmod +x ~/.config/rex/secrets/restore-secrets.sh
cp ~/.config/rex/secrets/secrets-session.service.example ~/.config/systemd/user/secrets-session.service
systemctl --user daemon-reload
systemctl --user enable --now secrets-session.service
```

## Disable / rollback

```sh
systemctl --user disable --now secrets-session.service
rm -f ~/.config/systemd/user/secrets-session.service
systemctl --user daemon-reload
```

Note: `restore-secrets.sh` is idempotent — if a `Secrets` session already exists in `rex ls`, it exits `0` without creating a duplicate.
