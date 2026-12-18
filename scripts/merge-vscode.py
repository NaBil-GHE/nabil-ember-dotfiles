"""Patch selected JSONC settings while preserving comments and unrelated formatting."""
import json
from pathlib import Path
import re
import sys
import tempfile

tokens = re.compile(r'"(?:\\.|[^"\\])*"|//[^\n]*|/\*.*?\*/|\s+|[^\s"/{}\[\],:]+|.', re.S)


def merge(text, changes):
    parts = [m for m in tokens.finditer(text)
             if not m[0].isspace() and not m[0].startswith(("//", "/*"))]
    raw = "".join(m[0] for i, m in enumerate(parts)
                  if not (m[0] == "," and parts[i+1][0] in ("}", "]")))
    if not isinstance(json.loads(raw), dict):
        raise ValueError("Expected a settings object")
    edits = []

    def patch(start, updates):
        missing = updates.copy()
        i = start + 1
        while parts[i][0] != "}":
            key = json.loads(parts[i][0])
            first = i + 2
            i = first
            depth = 0
            while depth or parts[i][0] not in (",", "}"):
                depth += int(parts[i][0] in ("{", "[")) - int(parts[i][0] in ("}", "]"))
                i += 1
            if key in updates:
                missing.pop(key, None)
                value = updates[key]
                if isinstance(value, dict) and parts[first][0] == "{":
                    patch(first, value)
                else:
                    edits.append((parts[first].start(), parts[i-1].end(), json.dumps(value)))
            if parts[i][0] == ",":
                i += 1
        if missing:
            pos = parts[start].end()
            fields = json.dumps(missing, indent=2)[1:-1].rstrip()
            edits.append((pos, pos, fields + ("," if i > start + 1 else "\n")))

    patch(0, changes)
    for begin, end, replacement in sorted(edits, reverse=True):
        text = text[:begin] + replacement + text[end:]
    return text


src, dest = map(Path, sys.argv[1:3])
settings = json.loads(src.read_text())
keys = ("workbench.colorCustomizations", "files.watcherExclude", "search.exclude",
        "terminal.integrated.fontFamily", "telemetry.telemetryLevel")
old = dest.read_text(encoding="utf-8-sig") if dest.exists() else ""
result = merge(old if old.strip() else "{}\n", {k: settings[k] for k in keys if k in settings})
if "--check" not in sys.argv:
    dest.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", dir=dest.parent, delete=False) as out:
        out.write(result)
    Path(out.name).replace(dest)
