#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
THEME_DIR="$REPO_DIR/theme"
BACKUP_DIR="$HOME/.nabil-ember-backup"

WITH_VSCODE=false
WITH_ZRAM=false

for arg in "$@"; do
  case "$arg" in
    --with-vscode) WITH_VSCODE=true ;;
    --with-zram)   WITH_ZRAM=true ;;
    -h|--help)
      cat << 'EOF'
Nabil Ember — KDE Plasma 6 Installer

Usage:
  ./install.sh                  Install Nabil Ember theme, configs, icons, splash, lockscreen & CLI
  ./install.sh --with-vscode    Also merge Nabil Ember colors & performance settings into VS Code
  ./install.sh --with-zram      Also configure zstd ZRAM + low swappiness (requires sudo)

Rollback anytime:
  ./uninstall.sh
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $arg (use --help)"
      exit 1
      ;;
  esac
done

echo "🔥 Installing Nabil Ember for KDE Plasma 6..."

# 1. Auto-backup current user's KDE configs (first time only, so uninstall.sh always restores original!)
if [ ! -d "$BACKUP_DIR" ]; then
  echo "📦 Backing up your current KDE setup to $BACKUP_DIR..."
  mkdir -p "$BACKUP_DIR/config" "$BACKUP_DIR/gtk-3.0" "$BACKUP_DIR/gtk-4.0"
  for f in kdeglobals kglobalshortcutsrc konsolerc kwinrc kwinrulesrc kscreenlockerrc ksplashrc krunnerrc dolphinrc plasmanotifyrc baloofilerc klipperrc plasma-org.kde.plasma.desktop-appletsrc plasmashellrc plasmarc kcminputrc; do
    [ -f "$HOME/.config/$f" ] && cp -a "$HOME/.config/$f" "$BACKUP_DIR/config/"
  done
  [ -f "$HOME/.config/gtk-3.0/settings.ini" ] && cp -a "$HOME/.config/gtk-3.0/settings.ini" "$BACKUP_DIR/gtk-3.0/"
  [ -f "$HOME/.config/gtk-4.0/settings.ini" ] && cp -a "$HOME/.config/gtk-4.0/settings.ini" "$BACKUP_DIR/gtk-4.0/"
fi

# 2. Stop plasmashell cleanly via systemd before updating configs
systemctl --user stop plasma-plasmashell.service 2>/dev/null || true

# 3. Create target directories
mkdir -p "$HOME/.config" "$HOME/.config/autostart" "$HOME/.config/gtk-3.0" "$HOME/.config/gtk-4.0" \
  "$HOME/.local/share/color-schemes" "$HOME/.local/share/icons" \
  "$HOME/.local/share/konsole" "$HOME/.local/share/plasma/plasmoids" \
  "$HOME/.local/share/plasma/look-and-feel" "$HOME/.local/bin" \
  "$HOME/Pictures/Wallpapers"

# 4. Copy theme assets
cp -a "$THEME_DIR/config/"* "$HOME/.config/"
[ -d "$THEME_DIR/autostart" ] && cp -a "$THEME_DIR/autostart/"* "$HOME/.config/autostart/"
[ -d "$THEME_DIR/gtk-3.0" ] && cp -a "$THEME_DIR/gtk-3.0/"* "$HOME/.config/gtk-3.0/"
[ -d "$THEME_DIR/gtk-4.0" ] && cp -a "$THEME_DIR/gtk-4.0/"* "$HOME/.config/gtk-4.0/"
[ -d "$THEME_DIR/color-schemes" ] && cp -a "$THEME_DIR/color-schemes/"* "$HOME/.local/share/color-schemes/"
[ -d "$THEME_DIR/icons" ] && cp -a "$THEME_DIR/icons/"* "$HOME/.local/share/icons/"
[ -d "$THEME_DIR/konsole" ] && cp -a "$THEME_DIR/konsole/"* "$HOME/.local/share/konsole/"
[ -d "$THEME_DIR/plasmoids" ] && cp -a "$THEME_DIR/plasmoids/"* "$HOME/.local/share/plasma/plasmoids/"
[ -d "$THEME_DIR/look-and-feel" ] && cp -a "$THEME_DIR/look-and-feel/"* "$HOME/.local/share/plasma/look-and-feel/"
[ -d "$THEME_DIR/wallpapers" ] && cp -a "$THEME_DIR/wallpapers/"* "$HOME/Pictures/Wallpapers/"
[ -d "$THEME_DIR/bin" ] && cp -a "$THEME_DIR/bin/"* "$HOME/.local/bin/"
chmod +x "$HOME/.local/bin/nabil-os" "$HOME/.local/bin/sweet-mode-switch.sh" "$HOME/.local/bin/crimson-media.sh" "$HOME/.local/bin/enable-zram.sh" 2>/dev/null || true

# Install Lock Screen safely under look-and-feel (never shadow desktop shell!)
if [ -d "$THEME_DIR/lockscreen" ]; then
  rm -rf "$HOME/.local/share/plasma/shells/org.kde.plasma.desktop"
  mkdir -p "$HOME/.local/share/plasma/look-and-feel/Nabil-GHE/contents/lockscreen"
  cp -a "$THEME_DIR/lockscreen/"* "$HOME/.local/share/plasma/look-and-feel/Nabil-GHE/contents/lockscreen/"
fi

# 5. Rewrite any hardcoded /home/nabil-lunix paths to current user's $HOME (100% portable!)
if [ "$HOME" != "/home/nabil-lunix" ]; then
  for f in "$HOME/.config/plasmarc" "$HOME/.config/kscreenlockerrc" "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" \
           "$HOME/.local/share/plasma/plasmoids/nabil.sweetneon.hud/contents/ui/main.qml" \
           "$HOME/.local/share/plasma/plasmoids/nabil.crimson.media/contents/ui/main.qml"; do
    [ -f "$f" ] && sed -i "s|/home/nabil-lunix|$HOME|g" "$f"
  done
fi

# 6. Wire Bash prompt & ~/.local/bin into ~/.bashrc (idempotent)
if [ -f "$HOME/.bashrc" ]; then
  if ! grep -q "sweet-neon-prompt.sh" "$HOME/.bashrc"; then
    cat << 'EOF' >> "$HOME/.bashrc"

# Nabil Ember Terminal Prompt & CLI
export PATH="$HOME/.local/bin:$PATH"
[ -f "$HOME/.config/sweet-neon-prompt.sh" ] && source "$HOME/.config/sweet-neon-prompt.sh"
EOF
  fi
fi

# 7. Optional VS Code theme merge (safe, preserves friend's own settings!)
if [ "$WITH_VSCODE" = true ] && [ -f "$THEME_DIR/vscode/settings.json" ]; then
  echo "🎨 Merging Nabil Ember colors into VS Code..."
  mkdir -p "$HOME/.config/Code/User"
  python3 - "$THEME_DIR/vscode/settings.json" "$HOME/.config/Code/User/settings.json" << 'PYEOF'
import json, pathlib, sys
src = json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))
dst_p = pathlib.Path(sys.argv[2])
dst = json.loads(dst_p.read_text(encoding="utf-8")) if dst_p.exists() else {}
for key in ("workbench.colorCustomizations", "files.watcherExclude", "search.exclude"):
    if key in src:
        cur = dst.get(key, {})
        if not isinstance(cur, dict):
            cur = {}
        cur.update(src[key])
        dst[key] = cur
for key in ("terminal.integrated.fontFamily", "telemetry.telemetryLevel"):
    if key in src:
        dst[key] = src[key]
dst_p.write_text(json.dumps(dst, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
PYEOF
fi

# 8. Optional ZRAM + low swappiness
if [ "$WITH_ZRAM" = true ] && [ -x "$HOME/.local/bin/enable-zram.sh" ]; then
  "$HOME/.local/bin/enable-zram.sh"
fi

# 9. Refresh icon cache & reload KDE Plasma 6 safely via systemd
rm -f "$HOME/.cache/icon-cache.kcache"
qdbus6 org.kde.KWin /KWin reconfigure 2>/dev/null || true
systemctl --user restart plasma-kglobalaccel.service 2>/dev/null || true
systemctl --user start plasma-plasmashell.service 2>/dev/null || true

echo ""
echo "✅ Nabil Ember installed successfully!"
echo "   • Open a new Konsole tab and run: nabil-os help"
echo "   • To restore your previous KDE setup anytime, run: ./uninstall.sh"
