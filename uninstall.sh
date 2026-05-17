#!/usr/bin/env bash
# uninstall.sh — remove image-to-path. Leaves ~/Pictures/screenshots alone.
set -euo pipefail

BIN_DIR="$HOME/.local/bin"
UNIT_DIR="$HOME/.config/systemd/user"

say() { printf "\033[1;32m==>\033[0m %s\n" "$*"; }

if systemctl --user list-unit-files image-to-path.service >/dev/null 2>&1; then
  say "Stopping and disabling service"
  systemctl --user disable --now image-to-path.service 2>/dev/null || true
fi

say "Removing scripts and unit file"
rm -f "$BIN_DIR/image-to-path-daemon"
rm -f "$BIN_DIR/image-to-path-region"
rm -f "$BIN_DIR/image-to-path-region-clip"
rm -f "$BIN_DIR/image-to-path-bind-keys"
rm -f "$UNIT_DIR/image-to-path.service"

systemctl --user daemon-reload || true

say "Done. Your saved screenshots in ~/Pictures/screenshots were NOT deleted."
echo "If you bound GNOME keys via image-to-path-bind-keys, you may want to restore"
echo "the default screenshot shortcuts via Settings > Keyboard."
