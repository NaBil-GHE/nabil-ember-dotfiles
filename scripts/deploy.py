"""Track each installer destination before writing to it, including on upgrades."""
import json
import os
import re
from pathlib import Path
import shutil
import subprocess
import sys
import urllib.parse

home = Path.home()
theme = Path(__file__).resolve().parents[1] / "theme"
backup = home / ".nabil-ember-backup"
state = Path(os.environ.get("XDG_STATE_HOME") or home / ".local/state") / "nabil-ember/state.env"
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


PORTABLE_HOME = "/home/nabil-lunix"


def copy(src, dst):
    dst.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["cp", "-aT", src, dst], check=True)


def atomic_write_text(path, text):
    tmp = path.with_name(f".{path.name}.nabil-tmp-{os.getpid()}")
    tmp.write_text(text, encoding="utf-8")
    try:
        shutil.copymode(path, tmp)
    except OSError:
        pass
    tmp.replace(path)


def rewrite_home_paths(path):
    """Make deployed text configs portable without touching user-authored sources."""
    if not path.is_file() or path.is_symlink():
        return
    try:
        data = path.read_bytes()
    except OSError:
        return
    if PORTABLE_HOME.encode() not in data or b"\x00" in data:
        return
    try:
        text = data.decode("utf-8")
    except UnicodeDecodeError:
        return
    home_str = str(home)
    updated_lines = []
    for line in text.splitlines(keepends=True):
        if line.startswith(("Image=file://", "PreviewImage=file://")):
            key, value = line.split("=", 1)
            raw_url = value.rstrip("\r\n")
            suffix = value[len(raw_url):]
            parsed = urllib.parse.urlsplit(raw_url)
            url_path = urllib.parse.unquote(parsed.path)
            if PORTABLE_HOME in url_path:
                url_path = url_path.replace(PORTABLE_HOME, home_str)
                new_url = "file://" + urllib.parse.quote(url_path, safe="/:@")
                updated_lines.append(f"{key}={new_url}{suffix}")
                continue
        updated_lines.append(line.replace(PORTABLE_HOME, home_str))
    updated = "".join(updated_lines)
    if updated != text:
        atomic_write_text(path, updated)


def remove(path):
    if path.is_symlink() or path.is_file():
        path.unlink()
    elif path.is_dir():
        shutil.rmtree(path)


def configure_panel():
    layout = home / ".config/plasma-org.kde.plasma.desktop-appletsrc"
    text = layout.read_text()
    roots = [home / ".local/share", Path("/usr/share"), Path("/usr/local/share")]
    for previous, bundled in (("AndromedaLauncher", "org.kde.plasma.kickoff"),
                              ("KdeControlStation", "nabil.ember.controlcenter")):
        if any((root / "plasma/plasmoids" / previous / "metadata.json").is_file() for root in roots):
            continue
        text = text.replace(f"plugin={previous}\n", f"plugin={bundled}\n")
        text = text.replace(f'"name":"{previous}"', f'"name":"{bundled}"')
    colorizer = "plasma/plasmoids/luisbocanegra.panel.colorizer"
    if not any((root / colorizer).is_dir() for root in roots):
        sections = re.split(r"(?m)(?=^\[Containments\]|^\[ScreenMapping\])", text)
        removed = {section.splitlines()[0] for section in sections
                   if "\nplugin=luisbocanegra.panel.colorizer\n" in section}
        text = "".join(section for section in sections
                       if not section.startswith(tuple(removed)))
        for header in removed:
            applet = header.rsplit("[", 1)[1].rstrip("]")
            text = re.sub(r"(?m)^AppletOrder=(.*)$",
                          lambda m: "AppletOrder=" + ";".join(
                              item for item in m[1].split(";") if item != applet), text)
    clock = "[Containments][392][Applets][425]\nplugin=nabil.sweetneon.clock\n\n"
    text = text.replace("[Containments][392][General]", clock + "[Containments][392][General]")
    text = re.sub(r"(?m)^(ItemGeometries(?:Horizontal|-1920x1080)=)$",
                  r"\g<1>Applet-425:40,60,300,144,0;", text)
    # Keep panel geometry independent of the original monitor resolution.
    sections = "[Containments][397][Applets][422]\nplugin=nabil.crimson.media\n\n"
    text = text.replace("[Containments][397][General]", sections + "[Containments][397][General]")
    text = text.replace("AppletOrder=398;399;410;411;412;417",
                        "AppletOrder=398;399;410;411;412;422;417")
    atomic_write_text(layout, text)


def deploy(vscode):
    files = {str(Path(dest) / src.name): src
             for folder, dest in targets.items()
             for src in (theme / folder).glob("*") if not src.name.startswith(".")}
    files[".local/share/nabil-ember/settings"] = theme / "settings"
    files[".local/share/nabil-ember/gallery"] = theme / "gallery"
    files[".local/share/nabil-ember/zram-config.sh"] = Path(__file__).with_name("zram-config.sh")
    for version in ("gtk-3.0", "gtk-4.0"):
        files[f".local/share/nabil-ember/{version}.css"] = theme / version / "gtk.css"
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
    if not manifest.exists():
        saved_state = backup / "state.env"
        remove(saved_state)
        if os.path.lexists(state):
            copy(state, saved_state)
        (backup / "state-path").write_text(str(state))
    tmp = manifest.with_suffix(".tmp")
    tmp.write_text(json.dumps(records, indent=2))
    tmp.replace(manifest)
    if state.is_symlink():
        state.unlink()
    for name, src in files.items():
        path = home / name
        if src is not None:
            if path.is_symlink():
                path.unlink()
            copy(src, path)
            if name.startswith(".config/"):
                rewrite_home_paths(path)
        elif path.is_symlink() and name == ".config/kwinrulesrc":
            path.unlink()

    profile = home / ".local/share/konsole/CrimsonEmber.profile"
    if shutil.which("fc-list"):
        fonts = subprocess.check_output(["fc-list", ":", "family"], text=True).splitlines()
        chosen = next((f for f in ("JetBrainsMono Nerd Font", "JetBrains Mono", "Hack")
                       if any(f in line.split(",") for line in fonts)), "Monospace")
        atomic_write_text(profile, profile.read_text().replace("JetBrainsMono Nerd Font", chosen))
    configure_panel()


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
    state_path = backup / "state-path"
    if state_path.exists() and state_path.read_text() == str(state):
        if state.is_file() or state.is_symlink():
            state.unlink()
        if os.path.lexists(backup / "state.env"):
            copy(backup / "state.env", state)
    manifest.replace(backup / "restored.json")


if __name__ == "__main__":
    if sys.argv[1] == "deploy":
        deploy(sys.argv[2] == "true")
    elif sys.argv[1] == "restore":
        restore()
    else:
        sys.exit("Expected deploy or restore")
