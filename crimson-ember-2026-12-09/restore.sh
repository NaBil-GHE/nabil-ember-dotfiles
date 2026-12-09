#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Restoring Nabil Ember setup from $SCRIPT_DIR..."
systemctl --user stop plasma-plasmashell.service 2>/dev/null || true

mkdir -p "$HOME/.config" "$HOME/.config/gtk-3.0" "$HOME/.config/gtk-4.0" \
  "$HOME/.local/share/color-schemes" "$HOME/.local/share/icons" \
  "$HOME/.local/share/konsole" "$HOME/.local/share/plasma/plasmoids" \
  "$HOME/.local/share/plasma/look-and-feel" "$HOME/.local/bin" \
  "$HOME/Pictures/Wallpapers"

cp -a "$SCRIPT_DIR/config/"* "$HOME/.config/"
[ -d "$SCRIPT_DIR/gtk-3.0" ] && cp -a "$SCRIPT_DIR/gtk-3.0/"* "$HOME/.config/gtk-3.0/" 2>/dev/null || true
[ -d "$SCRIPT_DIR/gtk-4.0" ] && cp -a "$SCRIPT_DIR/gtk-4.0/"* "$HOME/.config/gtk-4.0/" 2>/dev/null || true
[ -d "$SCRIPT_DIR/color-schemes" ] && cp -a "$SCRIPT_DIR/color-schemes/"* "$HOME/.local/share/color-schemes/" 2>/dev/null || true
[ -d "$SCRIPT_DIR/icons" ] && cp -a "$SCRIPT_DIR/icons/"* "$HOME/.local/share/icons/" 2>/dev/null || true
[ -d "$SCRIPT_DIR/konsole" ] && cp -a "$SCRIPT_DIR/konsole/"* "$HOME/.local/share/konsole/" 2>/dev/null || true
[ -d "$SCRIPT_DIR/plasmoids" ] && cp -a "$SCRIPT_DIR/plasmoids/"* "$HOME/.local/share/plasma/plasmoids/" 2>/dev/null || true
[ -d "$SCRIPT_DIR/look-and-feel" ] && cp -a "$SCRIPT_DIR/look-and-feel/"* "$HOME/.local/share/plasma/look-and-feel/" 2>/dev/null || true
if [ -d "$SCRIPT_DIR/lockscreen" ]; then
  mkdir -p "$HOME/.local/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen"
  [ -f "/usr/share/plasma/shells/org.kde.plasma.desktop/metadata.json" ] && cp -a "/usr/share/plasma/shells/org.kde.plasma.desktop/metadata.json" "$HOME/.local/share/plasma/shells/org.kde.plasma.desktop/"
  cp -a "$SCRIPT_DIR/lockscreen/"* "$HOME/.local/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/"
fi
[ -f "$SCRIPT_DIR/vscode/settings.json" ] && mkdir -p "$HOME/.config/Code/User" && cp -a "$SCRIPT_DIR/vscode/settings.json" "$HOME/.config/Code/User/settings.json"
[ -d "$SCRIPT_DIR/bin" ] && cp -a "$SCRIPT_DIR/bin/"* "$HOME/.local/bin/" 2>/dev/null || true
chmod +x "$HOME/.local/bin/nabil-os" "$HOME/.local/bin/sweet-mode-switch.sh" "$HOME/.local/bin/crimson-media.sh" 2>/dev/null || true
[ -d "$SCRIPT_DIR/wallpapers" ] && cp -a "$SCRIPT_DIR/wallpapers/"* "$HOME/Pictures/Wallpapers/" 2>/dev/null || true

rm -f "$HOME/.cache/icon-cache.kcache"
qdbus6 org.kde.KWin /KWin reconfigure 2>/dev/null || true
systemctl --user restart plasma-kglobalaccel.service 2>/dev/null || true
systemctl --user start plasma-plasmashell.service
echo "Done! Nabil Ember has been restored."
