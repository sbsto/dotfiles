#!/bin/sh
# Idempotently ensures the standalone Rex "Secrets" session exists on LAB.
# Safe to run on boot after rex.service starts; does not touch mgr.service.
set -eu

export PATH="$HOME/.local/bin:$HOME/.local/share/mise/shims:$PATH"
LAYOUT="$HOME/.config/rex/secrets/layout.lua"

if ! command -v rex >/dev/null 2>&1; then
  echo "rex binary not found on PATH" >&2
  exit 1
fi
if ! command -v jq >/dev/null 2>&1; then
  echo "jq binary not found on PATH" >&2
  exit 1
fi
if [ ! -f "$LAYOUT" ]; then
  echo "missing layout: $LAYOUT" >&2
  exit 1
fi

# Exit cleanly if a secrets session is already running (case-insensitive check).
if rex ls --json 2>/dev/null | jq -e '.sessions[]? | select((.label // "" | ascii_downcase) == "secrets")' >/dev/null; then
  echo "secrets session already running"
  exit 0
fi

OUT=$(rex new secrets --window Secrets --json)
SID=$(printf '%s' "$OUT" | jq -r '.session_id // empty')
OLD_BLOCK=$(printf '%s' "$OUT" | jq -r '.initial_windows[0].block_ids[0] // empty')
if [ -z "$SID" ]; then
  echo "failed to create Secrets session" >&2
  exit 1
fi

rex do -s "$SID" "$LAYOUT" >/dev/null
if [ -n "$OLD_BLOCK" ]; then
  rex block close -s "$SID" -- "$OLD_BLOCK" >/dev/null 2>&1 || true
fi
echo "Restored Secrets session: $SID"
