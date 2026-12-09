#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Restoring Sweet Neon 2.0 from $SCRIPT_DIR..."
systemctl --user stop plasma-plasmashell.service 2>/dev/null || true

cp -a "$SCRIPT_DIR/config/"* "$HOME/.config/"
[ -f "$SCRIPT_DIR/gtk-3.0/settings.ini" ] && mkdir -p "$HOME/.config/gtk-3.0" && cp -a "$SCRIPT_DIR/gtk-3.0/settings.ini" "$HOME/.config/gtk-3.0/"
[ -f "$SCRIPT_DIR/gtk-4.0/settings.ini" ] && mkdir -p "$HOME/.config/gtk-4.0" && cp -a "$SCRIPT_DIR/gtk-4.0/settings.ini" "$HOME/.config/gtk-4.0/"
mkdir -p "$HOME/.local/share/konsole" "$HOME/.local/share/plasma/plasmoids" "$HOME/.local/bin" "$HOME/Pictures/Wallpapers" "$HOME/.local/share/plasma/look-and-feel"
cp -a "$SCRIPT_DIR/konsole/"* "$HOME/.local/share/konsole/"
cp -a "$SCRIPT_DIR/plasmoids/"* "$HOME/.local/share/plasma/plasmoids/"
cp -a "$SCRIPT_DIR/bin/"* "$HOME/.local/bin/"
chmod +x "$HOME/.local/bin/sweet-mode-switch.sh"
cp -a "$SCRIPT_DIR/wallpapers/"* "$HOME/Pictures/Wallpapers/"
[ -d "$SCRIPT_DIR/look-and-feel/Nabil-GHE" ] && cp -a "$SCRIPT_DIR/look-and-feel/Nabil-GHE" "$HOME/.local/share/plasma/look-and-feel/"

qdbus6 org.kde.KWin /KWin reconfigure 2>/dev/null || true
systemctl --user restart plasma-kglobalaccel.service 2>/dev/null || true
systemctl --user start plasma-plasmashell.service
echo "Done! Sweet Neon 2.0 has been restored."
