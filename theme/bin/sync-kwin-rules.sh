#!/usr/bin/env bash
# Dynamically binds KWin workspace rules to the live Virtual Desktop UUIDs on any machine.
set -euo pipefail

if ! command -v qdbus6 >/dev/null 2>&1; then
  echo "qdbus6 not found; skipping dynamic KWin rules sync." >&2
  exit 0
fi

# Ensure 4 virtual desktops exist
COUNT=$(qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.count 2>/dev/null || echo 0)
if [ "$COUNT" -lt 4 ] && [ "$COUNT" -gt 0 ]; then
  for i in $(seq "$COUNT" 3); do
    qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.createDesktop "$i" "Desktop $((i + 1))" >/dev/null 2>&1 || true
  done
fi

python3 - << 'PYEOF'
import pathlib, re, subprocess, sys

try:
    raw = subprocess.check_output(
        ["qdbus6", "--literal", "org.kde.KWin", "/VirtualDesktopManager", "org.kde.KWin.VirtualDesktopManager.desktops"],
        text=True,
        stderr=subprocess.DEVNULL,
    )
except Exception:
    sys.exit(0)

uuids = re.findall(r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}", raw)
if len(uuids) < 4:
    sys.exit(0)

d1, d2, _, d4 = uuids[:4]
rules = f"""[1]
Description=Brave -> Desktop 1 (Web)
desktops={d1}
desktopsrule=3
wmclass=brave-browser
wmclassmatch=2

[2]
Description=VS Code -> Desktop 2 (Code)
desktops={d2}
desktopsrule=3
wmclass=code
wmclassmatch=2

[3]
Description=Telegram -> Desktop 4 (Chat)
desktops={d4}
desktopsrule=3
wmclass=telegram
wmclassmatch=2

[4]
Description=Discord -> Desktop 4 (Chat)
desktops={d4}
desktopsrule=3
wmclass=discord
wmclassmatch=2

[General]
count=4
rules=1,2,3,4
"""
(pathlib.Path.home() / ".config/kwinrulesrc").write_text(rules, encoding="utf-8")
print("Synced kwinrulesrc to live Virtual Desktop UUIDs:", uuids[:4])
PYEOF

qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
