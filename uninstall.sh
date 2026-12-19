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

bash "$(dirname "${BASH_SOURCE[0]}")/scripts/zram-config.sh" restore

if systemctl --user is-active --quiet nabil-ember-focus.service; then
  systemctl --user stop nabil-ember-focus.service
fi
log "Stopping plasmashell cleanly..."
source "$(dirname "${BASH_SOURCE[0]}")/scripts/plasma-session.sh"
pause_plasma

log "Restoring original KDE configs..."
python3 "$(dirname "${BASH_SOURCE[0]}")/scripts/deploy.py" restore

# Remove marked ~/.bashrc block if present
if [ -f "$BACKUP_DIR/bash-hook" ] && [ -f "$HOME/.bashrc" ] && grep -q "# >>> NABIL EMBER >>>" "$HOME/.bashrc"; then
  sed -i --follow-symlinks '/# >>> NABIL EMBER >>>/,/# <<< NABIL EMBER <<</d' "$HOME/.bashrc"
fi

rm -f "$BACKUP_DIR/bash-hook"
rm -f "$HOME/.cache/icon-cache.kcache"
qdbus6 org.kde.KWin /KWin reconfigure 2>/dev/null || true
systemctl --user restart plasma-kglobalaccel.service 2>/dev/null || true
resume_plasma

log "✅ Rollback complete! Log saved to $LOG_FILE"
