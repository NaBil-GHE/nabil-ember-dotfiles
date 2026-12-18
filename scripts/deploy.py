"""Track each installer destination before writing to it, including on upgrades."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

home = Path.home()
theme = Path(__file__).resolve().parents[1] / "theme"
backup = home / ".nabil-ember-backup"
manifest = backup / "manifest.json"
targets = {
    "config": ".config",
    "autostart": ".config/autostart",
    "gtk-3.0": ".config/gtk-3.0",
    "gtk-4.0": ".config/gtk-4.0",
    "color-schemes": ".local/share/color-schemes",
    "icons": ".local/share/icons",
    "konsole": ".local/share/konsole",
    "look-and-feel": ".local/share/plasma/look-and-feel",
    "wallpapers": "Pictures/Wallpapers",
    "qml": ".local/share/nabil-ember/qml",
    "bin": ".local/bin",
    "plasmoids": ".local/share/plasma/plasmoids",
}


def copy(src, dst):
    dst.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["cp", "-aT", src, dst], check=True)


def remove(path):
    if path.is_symlink() or path.is_file():
        path.unlink()
    elif path.is_dir():
        shutil.rmtree(path)


def deploy(vscode):
    files = {str(Path(dest) / src.name): src
             for folder, dest in targets.items()
             for src in (theme / folder).glob("*") if not src.name.startswith(".")}
    files[".config/kwinrulesrc"] = None  # generated from live desktop IDs
    if Path("/usr/share/plasma/shells/org.kde.plasma.desktop/contents").is_dir():
        files[".local/share/plasma/shells/org.kde.plasma.desktop"] = None
    if vscode:
        files[".config/Code/User/settings.json"] = None
    backup.mkdir(mode=0o700, exist_ok=True)
    records = json.loads(manifest.read_text()) if manifest.exists() else {}
    for name in files:
        if name in records:
            continue
        path = home / name
        saved = backup / "originals" / name
        records[name] = os.path.lexists(path)
        if records[name]:
            remove(saved)  # retry an interrupted backup
            copy(path, saved)
    tmp = manifest.with_suffix(".tmp")
    tmp.write_text(json.dumps(records, indent=2))
    tmp.replace(manifest)
    for name, src in files.items():
        path = home / name
        if src is not None:
            if path.is_symlink():
                path.unlink()
            copy(src, path)
        elif path.is_symlink() and name == ".config/kwinrulesrc":
            path.unlink()


def restore():
    if not manifest.exists():
        if (backup / "restored.json").exists():
            sys.exit("Already restored")
        # Old installers only saved these files. Never infer ownership of other paths.
        if not (backup / "config").is_dir():
            sys.exit("No complete backup found")
        for folder in ("config", "gtk-3.0", "gtk-4.0"):
            for src in (backup / folder).glob("*"):
                copy(src, home / targets[folder] / src.name)
        print("Legacy backup restored. Untracked assets left untouched.")
        return
    records = json.loads(manifest.read_text())
    for name, existed in records.items():
        path = Path(name)
        if path.is_absolute() or ".." in path.parts or len(path.parts) < 2:
            sys.exit(f"Invalid backup path: {name}")
        if existed and not os.path.lexists(backup / "originals" / name):
            sys.exit(f"Incomplete backup: {name}")
    for name, existed in records.items():
        remove(home / name)
        if existed:
            copy(backup / "originals" / name, home / name)
    manifest.replace(backup / "restored.json")


if __name__ == "__main__":
    if sys.argv[1] == "deploy":
        deploy(sys.argv[2] == "true")
    elif sys.argv[1] == "restore":
        restore()
    else:
        sys.exit("Expected deploy or restore")
