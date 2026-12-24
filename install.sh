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

check_plasma_version() {
  local raw version major
  raw=$(plasmashell --version 2>/dev/null || true)
  version=$(printf '%s\n' "$raw" | grep -oE '[0-9]+(\.[0-9]+)+' | head -1 || true)
  if [ -z "$version" ]; then
    log "Warning: could not determine Plasma version; continuing."
    return 0
  fi
  major=${version%%.*}
  if [ "$major" -lt 6 ]; then
    echo "Error: KDE Plasma 6 is required (found Plasma $version)." >&2
    exit 1
  fi
  log "Detected KDE Plasma $version"
}

DISTRO=$(detect_distro)
log "Detected distribution: $DISTRO"
check_dependencies
check_plasma_version

if [ "$DRY_RUN" = true ]; then
  log "[DRY-RUN] Would back up existing KDE configs to $BACKUP_DIR (if not present)"
  log "[DRY-RUN] Would deploy Nabil Ember configs, icons, Konsole, GTK3/4, Splash, Lock Screen, and 5 QML Plasmoids"
  log "[DRY-RUN] Would sync shared NabilEmber QML module into each Plasmoid, NabilControlCenter into the Control Center, NabilLauncher into the Launcher, and deploy NabilSettings for Ember Settings"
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

if [ "$WITH_VSCODE" = true ]; then
  python3 "$REPO_DIR/scripts/merge-vscode.py" "$THEME_DIR/vscode/settings.json" "$HOME/.config/Code/User/settings.json" --check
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

# 3. Stop plasmashell cleanly via systemd before config copy
source "$(dirname "${BASH_SOURCE[0]}")/scripts/plasma-session.sh"
pause_plasma

log "Saving originals and deploying managed files..."
python3 "$REPO_DIR/scripts/deploy.py" deploy "$WITH_VSCODE"
chmod +x "$HOME/.local/bin/"{nabil-os,sweet-mode-switch.sh,crimson-media.sh,enable-zram.sh,install-lockscreen.sh,sync-kwin-rules.sh} 2>/dev/null || true

# Deploy all custom Plasmoids and bundle shared NabilEmber QML module into each
for pdir in "$THEME_DIR/plasmoids/"*; do
  [ -d "$pdir" ] || continue
  pname=$(basename "$pdir")
  rm -rf "$HOME/.local/share/plasma/plasmoids/$pname/contents/ui/NabilEmber"
  cp -a "$THEME_DIR/qml/NabilEmber" "$HOME/.local/share/plasma/plasmoids/$pname/contents/ui/NabilEmber"
  if [ ! -f "$HOME/.local/share/plasma/plasmoids/$pname/contents/ui/NabilEmber/qmldir" ]; then
    echo "Error: shared NabilEmber QML module missing for $pname" >&2
    exit 1
  fi
  if [ "$pname" = "nabil.ember.controlcenter" ]; then
    rm -rf "$HOME/.local/share/plasma/plasmoids/$pname/contents/ui/NabilControlCenter"
    cp -a "$THEME_DIR/qml/NabilControlCenter" "$HOME/.local/share/plasma/plasmoids/$pname/contents/ui/NabilControlCenter"
    if [ ! -f "$HOME/.local/share/plasma/plasmoids/$pname/contents/ui/NabilControlCenter/qmldir" ]; then
      echo "Error: Control Center presentation QML module missing for $pname" >&2
      exit 1
    fi
  fi
  if [ "$pname" = "nabil.ember.launcher" ]; then
    rm -rf "$HOME/.local/share/plasma/plasmoids/$pname/contents/ui/NabilLauncher"
    cp -a "$THEME_DIR/qml/NabilLauncher" "$HOME/.local/share/plasma/plasmoids/$pname/contents/ui/NabilLauncher"
    if [ ! -f "$HOME/.local/share/plasma/plasmoids/$pname/contents/ui/NabilLauncher/qmldir" ] \
       || [ ! -f "$HOME/.local/share/plasma/plasmoids/$pname/contents/ui/NabilLauncher/launcherSearch.js" ]; then
      echo "Error: Launcher presentation QML module missing for $pname" >&2
      exit 1
    fi
  fi
done

# Safe Lock Screen overlay
if [ -d "$THEME_DIR/lockscreen" ]; then
  "$HOME/.local/bin/install-lockscreen.sh" "$THEME_DIR/lockscreen"
fi

# Portable HOME paths are resolved by scripts/deploy.py for every deployed config.

# 6. Idempotent ~/.bashrc hook (marked cleanly for uninstall.sh)
if [ -f "$HOME/.bashrc" ] && ! grep -q "# >>> NABIL EMBER >>>" "$HOME/.bashrc" && ! grep -q "sweet-neon-prompt.sh" "$HOME/.bashrc"; then
  touch "$BACKUP_DIR/bash-hook"
  if [[ -n $(tail -c 1 "$HOME/.bashrc") ]]; then printf "\n" >> "$HOME/.bashrc"; fi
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
  python3 "$REPO_DIR/scripts/merge-vscode.py" "$THEME_DIR/vscode/settings.json" "$HOME/.config/Code/User/settings.json"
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
