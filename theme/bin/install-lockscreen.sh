#!/usr/bin/env bash
# Installs the Nabil Liquid Glass lock screen.
# In Plasma 6 the lock screen lives inside the *shell* package (org.kde.plasma.desktop),
# not in the Look-and-Feel package. To avoid replacing the whole shell (which breaks
# panels/wallpaper), we build a user-level overlay made of symlinks to the system shell
# and a real `lockscreen/` directory with our QML files.
set -euo pipefail

SRC="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lockscreen}"
SYS="/usr/share/plasma/shells/org.kde.plasma.desktop"
DST="$HOME/.local/share/plasma/shells/org.kde.plasma.desktop"

if [ ! -d "$SYS/contents" ]; then
  echo "System Plasma shell package not found at $SYS - skipping lock screen." >&2
  exit 0
fi
if [ ! -d "$SRC" ]; then
  echo "Lock screen sources not found at $SRC" >&2
  exit 1
fi

mkdir -p "$(dirname "$DST")"
stage=$(mktemp -d "$DST.stage.XXXXXX")
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/contents/lockscreen"
ln -s "$SYS/metadata.json" "$stage/metadata.json"
for item in "$SYS"/contents/*; do
  name=$(basename "$item")
  if [[ "$name" != lockscreen ]]; then
    ln -s "$item" "$stage/contents/$name"
  fi
done
cp -a "$SRC/." "$stage/contents/lockscreen/"
for item in "$SYS"/contents/lockscreen/*; do
  name=$(basename "$item")
  if [[ -e "$item" && ! -e "$stage/contents/lockscreen/$name" ]]; then
    ln -s "$item" "$stage/contents/lockscreen/$name"
  fi
done
touch "$stage/.nabil-ember"
if [[ -e "$DST" || -L "$DST" ]]; then
  if [[ ! -f "$DST/.nabil-ember" && ! -e "$HOME/.nabil-ember-backup/originals/.local/share/plasma/shells/org.kde.plasma.desktop" ]]; then
    echo "Existing shell requires a backup. Run install.sh first." >&2
    exit 1
  fi
  previous=$(mktemp -d "$DST.previous.XXXXXX")
  mv -T "$DST" "$previous/shell"
  if ! mv -T "$stage" "$DST"; then
    mv -T "$previous/shell" "$DST"
    exit 1
  fi
  rm -rf "$previous"
else
  mv -T "$stage" "$DST"
fi
echo "Lock screen installed at $DST/contents/lockscreen"
