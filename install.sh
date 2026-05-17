#!/usr/bin/env bash
# install.sh — one-shot installer for image-to-path
# Safe to re-run; will overwrite scripts but keep your ~/Pictures/screenshots data.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$HOME/.local/bin"
UNIT_DIR="$HOME/.config/systemd/user"
SAVE_DIR="${IMAGE_TO_PATH_DIR:-$HOME/Pictures/screenshots}"

say() { printf "\033[1;32m==>\033[0m %s\n" "$*"; }
warn() { printf "\033[1;33m!! \033[0m %s\n" "$*" >&2; }
die() { printf "\033[1;31mxx \033[0m %s\n" "$*" >&2; exit 1; }

# 1. system deps
need_apt=()
command -v xclip >/dev/null 2>&1 || need_apt+=(xclip)
command -v maim  >/dev/null 2>&1 || need_apt+=(maim)
if [ "${#need_apt[@]}" -gt 0 ]; then
  if command -v apt >/dev/null 2>&1; then
    say "Installing system packages: ${need_apt[*]} (sudo required)"
    sudo apt update -qq
    sudo apt install -y "${need_apt[@]}"
  else
    warn "Please install these packages manually before continuing: ${need_apt[*]}"
    warn "  Arch:    sudo pacman -S xclip maim"
    warn "  Fedora:  sudo dnf install xclip maim"
    die  "Re-run install.sh after installing the dependencies."
  fi
fi

# 2. python check
command -v python3 >/dev/null 2>&1 || die "python3 not found. Please install Python 3."

# 3. directories
mkdir -p "$BIN_DIR" "$UNIT_DIR" "$SAVE_DIR"

# 4. copy bins
say "Installing scripts to $BIN_DIR"
install -m 0755 "$REPO_DIR/bin/image-to-path-daemon"       "$BIN_DIR/"
install -m 0755 "$REPO_DIR/bin/image-to-path-region"       "$BIN_DIR/"
install -m 0755 "$REPO_DIR/bin/image-to-path-region-clip"  "$BIN_DIR/"
install -m 0755 "$REPO_DIR/bin/image-to-path-bind-keys"    "$BIN_DIR/"

# 5. copy systemd unit
say "Installing systemd user unit to $UNIT_DIR"
install -m 0644 "$REPO_DIR/systemd/image-to-path.service" "$UNIT_DIR/"

# 6. enable + start
say "Reloading systemd and starting service"
systemctl --user daemon-reload
systemctl --user enable --now image-to-path.service

# 7. PATH check
case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *) warn "$BIN_DIR is not on your PATH right now. It usually is after next login."
     warn "Add this to ~/.bashrc / ~/.zshrc if you want it immediately:"
     warn "  export PATH=\"\$HOME/.local/bin:\$PATH\"" ;;
esac

say "Done."
echo
echo "  Save dir:    $SAVE_DIR"
echo "  Service:     systemctl --user status image-to-path"
echo "  Logs:        journalctl --user -u image-to-path -f"
echo
echo "Try it: copy any image to the clipboard, then paste — you'll get a file path."
echo
echo "Optional, GNOME-only: bind PrintScreen / Ctrl+PrintScreen to region capture:"
echo "  $BIN_DIR/image-to-path-bind-keys"
