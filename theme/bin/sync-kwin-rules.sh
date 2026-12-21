#!/usr/bin/env bash
# Dynamically binds project-managed KWin workspace rules to the live Virtual Desktop UUIDs
# while preserving every unrelated user rule and preventing duplicates on repeated runs.
set -euo pipefail

if ! command -v qdbus6 >/dev/null 2>&1; then
  echo "qdbus6 not found; skipping dynamic KWin rules sync." >&2
  exit 0
fi

if ! command -v python3 >/dev/null 2>&1; then
  echo "python3 not found; cannot sync dynamic KWin rules." >&2
  exit 1
fi

# Ensure 4 virtual desktops exist
COUNT=$(qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.count 2>/dev/null || echo 0)
case "$COUNT" in
  ''|*[!0-9]*) COUNT=0 ;;
esac
if [ "$COUNT" -lt 4 ] && [ "$COUNT" -gt 0 ]; then
  for i in $(seq "$COUNT" 3); do
    qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.createDesktop "$i" "Desktop $((i + 1))" >/dev/null 2>&1 || true
  done
fi

python3 - << 'PYEOF'
import os
import re
import subprocess
import sys
from pathlib import Path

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
    print("Could not determine 4 virtual desktops; leaving KWin rules unchanged.", file=sys.stderr)
    sys.exit(0)

d1, d2, _, d4 = uuids[:4]
PREFIX = "Nabil Ember:"
managed_specs = [
    ("brave", "brave-browser", f"{PREFIX} Brave -> Desktop 1 (Web)", d1),
    ("vscode", "code", f"{PREFIX} VS Code -> Desktop 2 (Code)", d2),
    ("telegram", "telegram", f"{PREFIX} Telegram -> Desktop 4 (Chat)", d4),
    ("discord", "discord", f"{PREFIX} Discord -> Desktop 4 (Chat)", d4),
]
legacy_descriptions = {
    "Brave -> Desktop 1 (Web)": "brave-browser",
    "VS Code -> Desktop 2 (Code)": "code",
    "Telegram -> Desktop 4 (Chat)": "telegram",
    "Discord -> Desktop 4 (Chat)": "discord",
}
wmclass_to_key = {
    "brave-browser": "brave",
    "code": "vscode",
    "telegram": "telegram",
    "discord": "discord",
}

path = Path.home() / ".config/kwinrulesrc"
try:
    existing = path.read_text(encoding="utf-8") if path.exists() else ""
except OSError as exc:
    print(f"Could not read {path}: {exc}", file=sys.stderr)
    sys.exit(1)

# Parse into verbatim sections so unrelated rules and comments are preserved.
preamble = []
sections = []
current = None
for line in existing.splitlines(keepends=True):
    match = re.match(r"^\[([^\]]+)\]\s*$", line.rstrip("\r\n"))
    if match:
        current = {"name": match.group(1), "header": line, "lines": []}
        sections.append(current)
    elif current is None:
        preamble.append(line)
    else:
        current["lines"].append(line)


def section_values(section):
    values = {}
    for line in section["lines"]:
        if "=" in line and not line.lstrip().startswith("#"):
            key, value = line.split("=", 1)
            values.setdefault(key.strip(), []).append(value.strip())
    return values


def managed_key(section):
    if not re.fullmatch(r"\d+", section["name"]):
        return None
    values = section_values(section)
    wmclasses = values.get("wmclass", [])
    for desc in values.get("Description", []):
        if desc.startswith(PREFIX):
            for wm in wmclasses:
                if wm in wmclass_to_key:
                    return wmclass_to_key[wm]
            return "managed-" + section["name"]
        if desc in legacy_descriptions and legacy_descriptions[desc] in wmclasses:
            return wmclass_to_key.get(legacy_descriptions[desc], "managed-" + section["name"])
    return None


managed_ids = set()
reused_ids = {}
other_sections = []
general_section = None
for section in sections:
    key = managed_key(section)
    if key is not None:
        managed_ids.add(section["name"])
        reused_ids.setdefault(key, section["name"])
        continue
    if section["name"] == "General" and general_section is None:
        general_section = section
        continue
    other_sections.append(section)

used_ids = {int(s["name"]) for s in other_sections if re.fullmatch(r"\d+", s["name"])}
used_ids.update(int(value) for value in reused_ids.values() if re.fullmatch(r"\d+", value))
next_id = max(used_ids, default=0) + 1
assigned = {}
for key, _wmclass, _desc, _desktop in managed_specs:
    if key in reused_ids:
        assigned[key] = reused_ids[key]
    else:
        assigned[key] = str(next_id)
        next_id += 1

# Build General rules list: keep existing entries (minus replaced managed rules), then add ours.
general_lines = list(general_section["lines"]) if general_section else []
general_values = section_values(general_section) if general_section else {}
existing_rules_tokens = []
if "rules" in general_values:
    for token in general_values["rules"][-1].split(","):
        token = token.strip()
        if token and token not in managed_ids and token not in existing_rules_tokens:
            existing_rules_tokens.append(token)
else:
    for section in other_sections:
        if re.fullmatch(r"\d+", section["name"]):
            existing_rules_tokens.append(section["name"])

managed_id_order = [assigned[key] for key, _wmclass, _desc, _desktop in managed_specs]
final_rules = existing_rules_tokens + [rid for rid in managed_id_order if rid not in existing_rules_tokens]
rules_value = ",".join(final_rules)
count_value = str(len(final_rules))

general_lines = [line for line in general_lines
                 if not re.match(r"^\s*(count|rules)\s*=", line)]
general_lines.append(f"count={count_value}\n")
general_lines.append(f"rules={rules_value}\n")


def render(section, body_lines=None):
    header = section["header"] if section["header"].endswith("\n") else section["header"] + "\n"
    body = section["lines"] if body_lines is None else body_lines
    text = header + "".join(line if line.endswith("\n") else line + "\n" for line in body)
    return text.rstrip("\n")


blocks = []
if preamble:
    preamble_text = "".join(preamble).rstrip("\n")
    if preamble_text:
        blocks.append(preamble_text)
for section in other_sections:
    blocks.append(render(section))
for key, wmclass, description, desktop in managed_specs:
    blocks.append("\n".join([
        f"[{assigned[key]}]",
        f"Description={description}",
        f"desktops={desktop}",
        "desktopsrule=3",
        f"wmclass={wmclass}",
        "wmclassmatch=2",
    ]))
general_header = general_section["header"] if general_section else "[General]\n"
blocks.append(render({"header": general_header, "lines": general_lines}))

result = "\n\n".join(blocks) + "\n"
try:
    path.parent.mkdir(parents=True, exist_ok=True)
    mode = path.stat().st_mode & 0o777 if path.exists() else 0o644
    tmp = path.with_name(f".{path.name}.nabil-tmp-{os.getpid()}")
    tmp.write_text(result, encoding="utf-8")
    os.chmod(tmp, mode)
    tmp.replace(path)
except OSError as exc:
    print(f"Could not update {path}: {exc}", file=sys.stderr)
    sys.exit(1)

print("Synced managed Nabil Ember KWin rules to live Virtual Desktop UUIDs:", uuids[:4])
PYEOF

qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
