#!/usr/bin/env python3
"""List installed desktop applications as a stable JSON catalog for Settings."""
import json
import os
import pathlib
import sys


def data_dirs():
    home = pathlib.Path(os.environ.get("HOME", str(pathlib.Path.home())))
    config_home = pathlib.Path(os.environ.get("XDG_CONFIG_HOME") or home / ".config")
    data_home = pathlib.Path(os.environ.get("XDG_DATA_HOME") or home / ".local/share")
    del config_home
    dirs = [data_home / "applications"]
    raw = os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share"
    for entry in raw.split(":"):
        if entry:
            dirs.append(pathlib.Path(entry) / "applications")
    return dirs


def parse_desktop(path):
    section = None
    values = {}
    try:
        text = path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return None
    for raw_line in text.splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("[") and line.endswith("]"):
            section = line[1:-1]
            if section != "Desktop Entry" and "Name" in values:
                break
            continue
        if section != "Desktop Entry" or "=" not in line:
            continue
        key, value = line.split("=", 1)
        if key in ("Type", "Name", "Hidden", "NoDisplay"):
            values.setdefault(key, value.strip())
    if values.get("Type") != "Application":
        return None
    if values.get("Hidden", "").lower() == "true":
        return None
    if values.get("NoDisplay", "").lower() == "true":
        return None
    title = values.get("Name", "").replace("\\s", " ").replace("\t", " ").strip()
    if not title or any(ord(ch) < 32 or ord(ch) == 127 for ch in title):
        return None
    return title


def main():
    seen = set()
    apps = []
    for directory in data_dirs():
        if not directory.is_dir():
            continue
        try:
            entries = sorted(directory.iterdir(), key=lambda p: p.name.lower())
        except OSError:
            continue
        for path in entries:
            if not path.name.endswith(".desktop") or not path.is_file():
                continue
            if path.name in seen:
                continue
            seen.add(path.name)
            title = parse_desktop(path)
            if title is None:
                continue
            app_id = "app:" + path.name
            if len(app_id) > 200:
                continue
            apps.append({"id": app_id, "title": title})
    apps.sort(key=lambda item: (item["title"].lower(), item["id"]))
    json.dump(apps, sys.stdout, ensure_ascii=False, separators=(",", ":"))
    sys.stdout.write("\n")


if __name__ == "__main__":
    main()
