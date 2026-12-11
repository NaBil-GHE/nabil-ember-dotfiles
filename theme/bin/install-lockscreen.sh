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

rm -rf "$DST"
mkdir -p "$DST/contents"
cp -a "$SYS/metadata.json" "$DST/metadata.json"
for item in "$SYS"/contents/*; do
  name="$(basename "$item")"
  [ "$name" = "lockscreen" ] && continue
  cp -a "$item" "$DST/contents/$name"
done
mkdir -p "$DST/contents/lockscreen"

cp -a "$SRC/"* "$DST/contents/lockscreen/"
# Fill in any file a newer Plasma added that our copy does not have
for f in "$SYS"/contents/lockscreen/*; do
  b="$(basename "$f")"
  [ -e "$DST/contents/lockscreen/$b" ] || cp -a "$f" "$DST/contents/lockscreen/$b"
done
echo "Lock screen installed at $DST/contents/lockscreen"
