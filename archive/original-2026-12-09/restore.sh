#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Restoring KDE Plasma configs from $SCRIPT_DIR..."
cp -a "$SCRIPT_DIR/config/"* "$HOME/.config/"
[ -f "$SCRIPT_DIR/gtk-3.0/settings.ini" ] && mkdir -p "$HOME/.config/gtk-3.0" && cp -a "$SCRIPT_DIR/gtk-3.0/settings.ini" "$HOME/.config/gtk-3.0/"
[ -f "$SCRIPT_DIR/gtk-4.0/settings.ini" ] && mkdir -p "$HOME/.config/gtk-4.0" && cp -a "$SCRIPT_DIR/gtk-4.0/settings.ini" "$HOME/.config/gtk-4.0/"
[ -d "$SCRIPT_DIR/look-and-feel/Nabil-GHE" ] && mkdir -p "$HOME/.local/share/plasma/look-and-feel" && cp -a "$SCRIPT_DIR/look-and-feel/Nabil-GHE" "$HOME/.local/share/plasma/look-and-feel/"

echo "Reloading Plasma & KWin..."
qdbus6 org.kde.KWin /KWin reconfigure 2>/dev/null || true
systemctl --user restart plasma-plasmashell.service
echo "Done! Your backup has been restored."
