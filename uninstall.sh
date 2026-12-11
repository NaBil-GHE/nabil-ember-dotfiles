#!/usr/bin/env bash
set -euo pipefail

BACKUP_DIR="$HOME/.nabil-ember-backup"

if [ ! -d "$BACKUP_DIR" ]; then
  echo "No pre-install backup found at $BACKUP_DIR."
  exit 1
fi

echo "♻️  Restoring your original KDE Plasma setup from $BACKUP_DIR..."
systemctl --user stop plasma-plasmashell.service 2>/dev/null || true

cp -a "$BACKUP_DIR/config/"* "$HOME/.config/"
[ -f "$BACKUP_DIR/gtk-3.0/settings.ini" ] && cp -a "$BACKUP_DIR/gtk-3.0/settings.ini" "$HOME/.config/gtk-3.0/"
[ -f "$BACKUP_DIR/gtk-4.0/settings.ini" ] && cp -a "$BACKUP_DIR/gtk-4.0/settings.ini" "$HOME/.config/gtk-4.0/"
rm -f "$HOME/.config/gtk-3.0/gtk.css" "$HOME/.config/gtk-4.0/gtk.css"
rm -f "$HOME/.config/autostart/geoclue-demo-agent.desktop" \
      "$HOME/.config/autostart/org.gnome.Evolution-alarm-notify.desktop" \
      "$HOME/.config/autostart/org.kde.discover.notifier.desktop"
rm -rf "$HOME/.local/share/plasma/shells/org.kde.plasma.desktop"
rm -f "$HOME/.cache/icon-cache.kcache"

qdbus6 org.kde.KWin /KWin reconfigure 2>/dev/null || true
systemctl --user restart plasma-kglobalaccel.service 2>/dev/null || true
systemctl --user start plasma-plasmashell.service 2>/dev/null || true

echo "✅ Original KDE Plasma setup restored!"
