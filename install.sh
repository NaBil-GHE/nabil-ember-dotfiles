#!/usr/bin/env bash
# Nabil Ember — Portable, Idempotent KDE Plasma 6 Installer (Ubuntu & Arch Linux)
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
THEME_DIR="$REPO_DIR/theme"
BACKUP_DIR="$HOME/.nabil-ember-backup"
LOG_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/nabil-ember"
LOG_FILE="$LOG_DIR/install.log"

WITH_VSCODE=false
WITH_ZRAM=false
WITH_DEPS=false
AUTO_YES=false
DRY_RUN=false
THEME_CHOICE="ember"

for arg in "$@"; do
  case "$arg" in
    --with-vscode) WITH_VSCODE=true ;;
    --with-zram)   WITH_ZRAM=true ;;
    --with-deps)   WITH_DEPS=true ;;
    -y|--yes)      AUTO_YES=true ;;
    --dry-run)     DRY_RUN=true ;;
    --theme=*)     THEME_CHOICE="${arg#*=}" ;;
    -h|--help)
      cat << 'EOF'
Nabil Ember — KDE Plasma 6 Installer (Ubuntu & Arch Linux)

Usage:
  ./install.sh [options]

Options:
  --with-deps          Install distro-specific optional packages (Ubuntu/Arch, requires sudo)
  --with-vscode        Merge Nabil Ember colors & performance settings into VS Code
  --with-zram          Configure zstd ZRAM + vm.swappiness=10 (requires sudo)
  --theme=NAME         Initial theme: ember (default), nordic, minimal, ice
  --dry-run            Preview actions without modifying any files
  -y, --yes            Skip interactive confirmation prompt
  -h, --help           Show this help message

Rollback anytime:
  ./uninstall.sh
EOF
      exit 0
      ;;
    *)
      echo "Error: Unknown option '$arg' (run ./install.sh --help)" >&2
      exit 1
      ;;
  esac
done

case "$THEME_CHOICE" in
  ember|crimson|ice|nordic|minimal) ;;
  *) echo "Invalid theme: $THEME_CHOICE" >&2; exit 1 ;;
esac
if [ "$DRY_RUN" = false ]; then mkdir -p "$LOG_DIR"; fi
log() {
  local msg="[$(date '+%Y-%m-%d %H:%M:%S')] $*"
  echo "$msg"
  if [ "$DRY_RUN" = false ]; then
    echo "$msg" >> "$LOG_FILE"
  fi
}

detect_distro() {
  if [ -r /etc/os-release ]; then
    # shellcheck source=/dev/null
    source /etc/os-release
    case "${ID:-} ${ID_LIKE:-}" in
      *arch*) echo "arch" ;;
      *ubuntu*|*debian*) echo "ubuntu" ;;
      *) echo "${ID:-unknown}" ;;
    esac
  else
    echo "unknown"
  fi
}

check_dependencies() {
  local missing=()
  for cmd in plasmashell kwriteconfig6 qdbus6 python3 systemctl plasma-apply-colorscheme plasma-apply-desktoptheme; do
    command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
  done
  if [ "${#missing[@]}" -gt 0 ]; then
    echo "Error: Missing required KDE Plasma 6 dependencies: ${missing[*]}" >&2
    echo "Please install KDE Plasma 6 and Python 3 first." >&2
    exit 1
  fi
}

DISTRO=$(detect_distro)
log "Detected distribution: $DISTRO"
check_dependencies

if [ "$DRY_RUN" = true ]; then
  log "[DRY-RUN] Would back up existing KDE configs to $BACKUP_DIR (if not present)"
  log "[DRY-RUN] Would deploy Nabil Ember configs, icons, Konsole, GTK3/4, Splash, Lock Screen, and 5 QML Plasmoids"
  log "[DRY-RUN] Would sync shared NabilEmber QML module into each Plasmoid"
  log "[DRY-RUN] Would apply initial theme: $THEME_CHOICE and sync KWin workspace rules"
  [ "$WITH_DEPS" = true ] && log "[DRY-RUN] Would run scripts/install-deps-${DISTRO}.sh"
  [ "$WITH_VSCODE" = true ] && log "[DRY-RUN] Would merge Nabil Ember settings into VS Code"
  [ "$WITH_ZRAM" = true ] && log "[DRY-RUN] Would run enable-zram.sh ($DISTRO)"
  log "[DRY-RUN] Complete. No files were modified."
  exit 0
fi

if [ "$AUTO_YES" = false ]; then
  echo ""
  echo "This will back up your current KDE configs to $BACKUP_DIR and deploy Nabil Ember ($THEME_CHOICE)."
  read -r -p "Continue? [y/N] " reply
  if [[ ! "$reply" =~ ^[Yy]$ ]]; then
    echo "Installation cancelled."
    exit 0
  fi
fi

# 1. Optional distro-specific package installation
if [ "$WITH_DEPS" = true ]; then
  if [ -x "$REPO_DIR/scripts/install-deps-${DISTRO}.sh" ]; then
    log "Running distro dependency script for $DISTRO..."
    "$REPO_DIR/scripts/install-deps-${DISTRO}.sh"
  else
    log "No distro dependency script for '$DISTRO'; continuing with shared config deployment."
  fi
fi

# 2. One-time safe backup of original user configs
if [ ! -d "$BACKUP_DIR" ]; then
  log "Backing up existing KDE configs to $BACKUP_DIR..."
  mkdir -p "$BACKUP_DIR/config" "$BACKUP_DIR/gtk-3.0" "$BACKUP_DIR/gtk-4.0"
  for f in kdeglobals kglobalshortcutsrc konsolerc kwinrc kwinrulesrc kscreenlockerrc ksplashrc krunnerrc dolphinrc plasmanotifyrc baloofilerc klipperrc plasma-org.kde.plasma.desktop-appletsrc plasmashellrc plasmarc kcminputrc; do
    [ -f "$HOME/.config/$f" ] && cp -a "$HOME/.config/$f" "$BACKUP_DIR/config/"
  done
  [ -f "$HOME/.config/gtk-3.0/settings.ini" ] && cp -a "$HOME/.config/gtk-3.0/settings.ini" "$BACKUP_DIR/gtk-3.0/"
  [ -f "$HOME/.config/gtk-4.0/settings.ini" ] && cp -a "$HOME/.config/gtk-4.0/settings.ini" "$BACKUP_DIR/gtk-4.0/"
  [ -f "$HOME/.bashrc" ] && cp -a "$HOME/.bashrc" "$BACKUP_DIR/bashrc.bak"
fi

# 3. Stop plasmashell cleanly via systemd before config copy
source "$(dirname "${BASH_SOURCE[0]}")/scripts/plasma-session.sh"
pause_plasma

# 4. Deploy shared configs & assets
mkdir -p "$HOME/.config" "$HOME/.config/autostart" "$HOME/.config/gtk-3.0" "$HOME/.config/gtk-4.0" \
  "$HOME/.local/share/color-schemes" "$HOME/.local/share/icons" \
  "$HOME/.local/share/konsole" "$HOME/.local/share/plasma/plasmoids" \
  "$HOME/.local/share/plasma/look-and-feel" "$HOME/.local/bin" \
  "$HOME/.local/share/nabil-ember/qml" "$HOME/Pictures/Wallpapers"

for f in "$THEME_DIR/config/"*; do
  base=$(basename "$f")
  [ "$base" = "kwinrulesrc" ] && continue # Generated dynamically below
  cp -a "$f" "$HOME/.config/$base"
done
[ -d "$THEME_DIR/autostart" ] && cp -a "$THEME_DIR/autostart/"* "$HOME/.config/autostart/"
[ -d "$THEME_DIR/gtk-3.0" ] && cp -a "$THEME_DIR/gtk-3.0/"* "$HOME/.config/gtk-3.0/"
[ -d "$THEME_DIR/gtk-4.0" ] && cp -a "$THEME_DIR/gtk-4.0/"* "$HOME/.config/gtk-4.0/"
[ -d "$THEME_DIR/color-schemes" ] && cp -a "$THEME_DIR/color-schemes/"* "$HOME/.local/share/color-schemes/"
[ -d "$THEME_DIR/icons" ] && cp -a "$THEME_DIR/icons/"* "$HOME/.local/share/icons/"
[ -d "$THEME_DIR/konsole" ] && cp -a "$THEME_DIR/konsole/"* "$HOME/.local/share/konsole/"
[ -d "$THEME_DIR/look-and-feel" ] && cp -a "$THEME_DIR/look-and-feel/"* "$HOME/.local/share/plasma/look-and-feel/"
[ -d "$THEME_DIR/wallpapers" ] && cp -a "$THEME_DIR/wallpapers/"* "$HOME/Pictures/Wallpapers/"
[ -d "$THEME_DIR/qml/NabilEmber" ] && cp -a "$THEME_DIR/qml/NabilEmber" "$HOME/.local/share/nabil-ember/qml/"
[ -d "$THEME_DIR/bin" ] && cp -a "$THEME_DIR/bin/"* "$HOME/.local/bin/"
chmod +x "$HOME/.local/bin/"{nabil-os,sweet-mode-switch.sh,crimson-media.sh,enable-zram.sh,install-lockscreen.sh,sync-kwin-rules.sh} 2>/dev/null || true

# Deploy all custom Plasmoids and bundle shared NabilEmber QML module into each
for pdir in "$THEME_DIR/plasmoids/"*; do
  [ -d "$pdir" ] || continue
  pname=$(basename "$pdir")
  cp -a "$pdir" "$HOME/.local/share/plasma/plasmoids/"
  rm -rf "$HOME/.local/share/plasma/plasmoids/$pname/contents/ui/NabilEmber"
  cp -a "$THEME_DIR/qml/NabilEmber" "$HOME/.local/share/plasma/plasmoids/$pname/contents/ui/NabilEmber"
done

# Safe Lock Screen overlay
if [ -d "$THEME_DIR/lockscreen" ]; then
  "$HOME/.local/bin/install-lockscreen.sh" "$THEME_DIR/lockscreen"
fi

# 5. Rewrite any /home/nabil-lunix references to $HOME for portability
if [ "$HOME" != "/home/nabil-lunix" ]; then
  for f in "$HOME/.config/plasmarc" "$HOME/.config/kscreenlockerrc" "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"; do
    [ -f "$f" ] && sed -i "s|/home/nabil-lunix|$HOME|g" "$f"
  done
fi

# 6. Idempotent ~/.bashrc hook (marked cleanly for uninstall.sh)
if [ -f "$HOME/.bashrc" ] && ! grep -q "# >>> NABIL EMBER >>>" "$HOME/.bashrc" && ! grep -q "sweet-neon-prompt.sh" "$HOME/.bashrc"; then
  cat << 'EOF' >> "$HOME/.bashrc"

# >>> NABIL EMBER >>>
export PATH="$HOME/.local/bin:$PATH"
[ -f "$HOME/.config/sweet-neon-prompt.sh" ] && source "$HOME/.config/sweet-neon-prompt.sh"
# <<< NABIL EMBER <<<
EOF
fi

# 7. Optional VS Code theme & perf merge
if [ "$WITH_VSCODE" = true ] && [ -f "$THEME_DIR/vscode/settings.json" ]; then
  log "Merging Nabil Ember settings into VS Code..."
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

# 8. Optional ZRAM setup
if [ "$WITH_ZRAM" = true ]; then
  "$HOME/.local/bin/enable-zram.sh"
fi

# 9. Apply selected theme, sync dynamic KWin rules, and restart Plasma cleanly
rm -f "$HOME/.cache/icon-cache.kcache"
"$HOME/.local/bin/sync-kwin-rules.sh"
"$HOME/.local/bin/nabil-os" theme "$THEME_CHOICE"
systemctl --user restart plasma-kglobalaccel.service 2>/dev/null || true
resume_plasma

log "✅ Nabil Ember installed successfully! Log saved to $LOG_FILE"
