#!/usr/bin/env bash
# Nabil Ember — Complete Rollback & Uninstaller
set -euo pipefail

BACKUP_DIR="$HOME/.nabil-ember-backup"
LOG_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/nabil-ember"
LOG_FILE="$LOG_DIR/uninstall.log"
AUTO_YES=false

for arg in "$@"; do
  case "$arg" in
    -y|--yes) AUTO_YES=true ;;
    -h|--help)
      echo "Usage: ./uninstall.sh [--yes]"
      exit 0
      ;;
  esac
done

mkdir -p "$LOG_DIR"
log() {
  local msg="[$(date '+%Y-%m-%d %H:%M:%S')] $*"
  echo "$msg"
  echo "$msg" >> "$LOG_FILE"
}

if [ ! -d "$BACKUP_DIR" ]; then
  echo "Error: No pre-install backup found at $BACKUP_DIR." >&2
  exit 1
fi

if [ "$AUTO_YES" = false ]; then
  echo "This will remove Nabil Ember custom assets and restore your pre-install KDE backup from $BACKUP_DIR."
  read -r -p "Continue with rollback? [y/N] " reply
  if [[ ! "$reply" =~ ^[Yy]$ ]]; then
    echo "Uninstall cancelled."
    exit 0
  fi
fi

log "Stopping plasmashell cleanly..."
systemctl --user stop plasma-plasmashell.service 2>/dev/null || true

log "Restoring original KDE configs..."
cp -a "$BACKUP_DIR/config/"* "$HOME/.config/"
[ -f "$BACKUP_DIR/gtk-3.0/settings.ini" ] && cp -a "$BACKUP_DIR/gtk-3.0/settings.ini" "$HOME/.config/gtk-3.0/"
[ -f "$BACKUP_DIR/gtk-4.0/settings.ini" ] && cp -a "$BACKUP_DIR/gtk-4.0/settings.ini" "$HOME/.config/gtk-4.0/"

log "Removing Nabil Ember custom overlays, plasmoids, icons, and helpers..."
rm -f "$HOME/.config/gtk-3.0/gtk.css" "$HOME/.config/gtk-4.0/gtk.css" "$HOME/.config/sweet-neon-prompt.sh"
rm -f "$HOME/.config/autostart/geoclue-demo-agent.desktop" \
      "$HOME/.config/autostart/org.gnome.Evolution-alarm-notify.desktop" \
      "$HOME/.config/autostart/org.kde.discover.notifier.desktop"
rm -rf "$HOME/.local/share/plasma/shells/org.kde.plasma.desktop" \
       "$HOME/.local/share/plasma/look-and-feel/CrimsonEmberSplash" \
       "$HOME/.local/share/plasma/plasmoids/nabil.sweetneon.hud" \
       "$HOME/.local/share/plasma/plasmoids/nabil.sweetneon.clock" \
       "$HOME/.local/share/plasma/plasmoids/nabil.crimson.media" \
       "$HOME/.local/share/plasma/plasmoids/nabil.ember.controlcenter" \
       "$HOME/.local/share/plasma/plasmoids/nabil.ember.launcher" \
       "$HOME/.local/share/icons/CrimsonEmber-Icons" \
       "$HOME/.local/share/icons/ObsidianIce-Icons" \
       "$HOME/.local/share/nabil-ember"
rm -f "$HOME/.local/share/color-schemes/CrimsonEmber.colors" \
      "$HOME/.local/share/color-schemes/ObsidianIce.colors" \
      "$HOME/.local/share/konsole/CrimsonEmber.colorscheme" \
      "$HOME/.local/share/konsole/CrimsonEmber.profile" \
      "$HOME/.local/share/konsole/ObsidianIce.colorscheme" \
      "$HOME/.local/share/konsole/ObsidianIce.profile" \
      "$HOME/.local/bin/nabil-os" \
      "$HOME/.local/bin/sweet-mode-switch.sh" \
      "$HOME/.local/bin/crimson-media.sh" \
      "$HOME/.local/bin/enable-zram.sh" \
      "$HOME/.local/bin/install-lockscreen.sh" \
      "$HOME/.local/bin/sync-kwin-rules.sh"

# Remove marked ~/.bashrc block if present
if [ -f "$HOME/.bashrc" ] && grep -q "# >>> NABIL EMBER >>>" "$HOME/.bashrc"; then
  sed -i '/# >>> NABIL EMBER >>>/,/# <<< NABIL EMBER <<</d' "$HOME/.bashrc"
fi

rm -f "$HOME/.cache/icon-cache.kcache"
qdbus6 org.kde.KWin /KWin reconfigure 2>/dev/null || true
systemctl --user restart plasma-kglobalaccel.service 2>/dev/null || true
systemctl --user start plasma-plasmashell.service 2>/dev/null || true

log "✅ Rollback complete! Log saved to $LOG_FILE"
