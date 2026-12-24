#!/usr/bin/env python3
"""Standard-library tests for Settings helper scripts and static contracts."""
import json
import os
import pathlib
import re
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
THEME = ROOT / "theme"
SETTINGS_MODULE = THEME / "qml" / "NabilSettings"
PREVIEW = THEME / "gallery" / "SettingsPreview.qml"
PREVIEW_WINDOW = THEME / "gallery" / "SettingsPreviewWindow.qml"
CONTROLLER = THEME / "settings" / "Settings.qml"
LAUNCHER = THEME / "plasmoids" / "nabil.ember.launcher" / "contents" / "ui" / "main.qml"


def desktop_entry(name, type_value="Application", hidden=None, nodisplay=None, extra=""):
    lines = ["[Desktop Entry]", f"Type={type_value}", f"Name={name}"]
    if hidden is not None:
        lines.append(f"Hidden={hidden}")
    if nodisplay is not None:
        lines.append(f"NoDisplay={nodisplay}")
    if extra:
        lines.append(extra)
    return "\n".join(lines) + "\n"


def test_launcher_apps():
    with tempfile.TemporaryDirectory(prefix="nabil-settings-apps-") as tmp:
        root = pathlib.Path(tmp)
        home = root / "home"
        data_home = home / ".local" / "share"
        system_a = root / "usr-a" / "share"
        system_b = root / "usr-b" / "share"
        local_apps = data_home / "applications"
        a_apps = system_a / "applications"
        b_apps = system_b / "applications"
        for directory in (local_apps, a_apps, b_apps):
            directory.mkdir(parents=True, exist_ok=True)

        (local_apps / "dolphin.desktop").write_text(desktop_entry("Dolphin File Manager"), encoding="utf-8")
        (local_apps / "kate.desktop").write_text(desktop_entry("Kate"), encoding="utf-8")
        # Same filename in a lower-priority directory must not shadow local.
        (a_apps / "kate.desktop").write_text(desktop_entry("Old Kate"), encoding="utf-8")
        (a_apps / "hidden.desktop").write_text(desktop_entry("Hidden App", hidden="true"), encoding="utf-8")
        (a_apps / "nodisplay.desktop").write_text(desktop_entry("No Display App", nodisplay="true"), encoding="utf-8")
        (a_apps / "link.desktop").write_text(desktop_entry("Link Entry", type_value="Link"), encoding="utf-8")
        (a_apps / "noname.desktop").write_text("[Desktop Entry]\nType=Application\n", encoding="utf-8")
        (a_apps / "bad-i18n.desktop").write_text(
            desktop_entry("Good", extra="Comment=ignored\n[Desktop Action Open]\nName=Ignored"),
            encoding="utf-8",
        )
        (b_apps / "zeta.desktop").write_text(desktop_entry("Zeta Tool"), encoding="utf-8")
        (b_apps / "alpha.desktop").write_text(desktop_entry("alpha tool"), encoding="utf-8")
        (b_apps / "not-a-desktop.txt").write_text(desktop_entry("Ignored"), encoding="utf-8")
        long_name = "app:" + "x" * 200
        (b_apps / (long_name[4:] + ".desktop")).write_text(desktop_entry("Too Long"), encoding="utf-8")

        env = os.environ.copy()
        env.update({
            "HOME": str(home),
            "XDG_CONFIG_HOME": str(home / ".config"),
            "XDG_DATA_HOME": str(data_home),
            "XDG_DATA_DIRS": f"{system_a}:{system_b}",
        })
        result = subprocess.run(
            [sys.executable, str(THEME / "settings" / "launcher_apps.py")],
            env=env,
            check=True,
            capture_output=True,
            text=True,
        )
        assert result.stderr == "", result.stderr
        assert result.stdout.endswith("\n")
        apps = json.loads(result.stdout)
        assert all(set(entry) == {"id", "title"} for entry in apps), apps
        assert all(entry["id"].startswith("app:") for entry in apps), apps
        by_id = {entry["id"]: entry["title"] for entry in apps}
        assert by_id["app:dolphin.desktop"] == "Dolphin File Manager"
        assert by_id["app:kate.desktop"] == "Kate", "local entry must shadow system copy"
        assert by_id["app:alpha.desktop"] == "alpha tool"
        assert by_id["app:zeta.desktop"] == "Zeta Tool"
        assert "app:hidden.desktop" not in by_id
        assert "app:nodisplay.desktop" not in by_id
        assert "app:link.desktop" not in by_id
        assert "app:noname.desktop" not in by_id
        assert by_id.get("app:bad-i18n.desktop") == "Good"
        assert not any(entry["id"] == long_name for entry in apps)
        # Sorted case-insensitively by title, then ID.
        keys = [(entry["title"].lower(), entry["id"]) for entry in apps]
        assert keys == sorted(keys), keys

        env_missing = dict(env, XDG_DATA_DIRS=str(root / "does-not-exist"))
        result = subprocess.run(
            [sys.executable, str(THEME / "settings" / "launcher_apps.py")],
            env=env_missing,
            check=True,
            capture_output=True,
            text=True,
        )
        assert isinstance(json.loads(result.stdout), list)
        assert result.stdout.strip().startswith("[")


def test_module_imports_and_boundaries():
    allowed_imports = {
        "QtQuick",
        "QtQuick.Layouts",
        "QtQuick.Window",
        "../NabilEmber",
        "../NabilLauncher/launcherSearch.js",
        "settingsLogic.js",
    }
    forbidden = re.compile(
        r"^\s*import\s+org\.kde\.|\bPlasma5Support\b|\bDataSource\b|\bPlasmaCore\b|"
        r"\bPlasmoidItem\b|\bBluezQt\.|\bMpris\.|\bKicker\.",
        re.MULTILINE,
    )
    for path in sorted(SETTINGS_MODULE.iterdir()):
        if path.suffix not in (".qml", ".js", ""):
            continue
        text = path.read_text(encoding="utf-8")
        assert not forbidden.search(text), f"presentation module imports/uses live Plasma APIs: {path}"
        if path.suffix == ".qml":
            for match in re.finditer(r"^import\s+(\S+)(?:\s+as\s+\w+)?\s*$", text, re.MULTILINE):
                target = match.group(1).strip('"')
                assert target in allowed_imports, (path.name, target)

    for path in (PREVIEW, PREVIEW_WINDOW):
        text = path.read_text(encoding="utf-8")
        assert not re.search(
            r"^\s*import\s+org\.kde\.|\bPlasma5Support\b|\bDataSource\b|\bPlasmaCore\b|"
            r"\bPlasmoidItem\b|\bBluezQt\.|\bMpris\.|\bKicker\.",
            text,
            re.MULTILINE,
        ), f"preview contains live Plasma functionality: {path.name}"
        assert "SettingsPanel" in text or "SettingsPreview" in text, f"{path.name} must use production presentation"

    galley = (THEME / "gallery" / "Gallery.qml").read_text(encoding="utf-8")
    assert "SettingsPreview" in galley
    assert 'settingsScenario' in galley

    qmldir = (SETTINGS_MODULE / "qmldir").read_text(encoding="utf-8")
    expected = [
        "SettingsPanel", "SettingsNav", "SettingsNavItem", "SettingsPageHeader",
        "SettingsStatusBanner", "SettingsThemeCard", "SettingsPerformanceCard",
        "SettingsTextInput", "SettingsOverviewPage", "SettingsAppearancePage",
        "SettingsDesktopPage", "SettingsWidgetsPage", "SettingsLauncherPage",
        "SettingsPerformancePage", "SettingsBackupPage", "SettingsAboutPage",
    ]
    for name in expected:
        assert name in qmldir, name
        assert (SETTINGS_MODULE / f"{name}.qml").is_file(), name
    assert (SETTINGS_MODULE / "settingsLogic.js").is_file()

    controller = CONTROLLER.read_text(encoding="utf-8")
    assert 'org.kde.plasma.plasma5support as Support' in controller
    assert 'DataSource' in controller
    assert 'nabil-settings-req=' in controller
    assert 'nabil-os ui-state' in controller
    assert 'NABIL_LAUNCHER_CONFLICT' in controller
    assert 'accent off' in controller
    # Appearance reset must never call wallpaper modification commands.
    reset_block = controller[controller.index("function requestAppearanceReset"):]
    reset_block = reset_block[:reset_block.index("function requestWallpaperNext")]
    assert "theme ember" in reset_block
    assert "wallpaper" not in reset_block

    version = (THEME / "settings" / "VERSION").read_text(encoding="utf-8").strip()
    assert re.fullmatch(r"\d+\.\d+\.\d+", version), version
    assert version == "2.4.0", version

    # Settings and Launcher must share the same lock path. KConfig itself uses
    # `<cfg>.lock`, so the custom coordination lock must remain `<cfg>.nabil.lock`.
    launcher = LAUNCHER.read_text(encoding="utf-8")
    for name, text in (("Settings.qml", controller), ("launcher main.qml", launcher)):
        assert 'lock="${cfg}.nabil.lock"' in text, name
        assert 'flock -w 3 "$lock"' in text, name
        assert 'NABIL_LAUNCHER_CONFLICT' in text, name
        assert '--group Launcher --key state --type string' in text, name
        assert 'kreadconfig6 --file' in text, name

    # Every allowlisted action ID exposed by Settings must exist in the Launcher.
    logic = (SETTINGS_MODULE / "settingsLogic.js").read_text(encoding="utf-8")
    ids = re.findall(r'id:\s*"(action:[^"]+)"', logic)
    assert len(ids) == len(set(ids))
    for action_id in ids:
        assert f'id: "{action_id}"' in launcher, f"launcher missing action {action_id}"


if __name__ == "__main__":
    test_launcher_apps()
    test_module_imports_and_boundaries()
    print("SETTINGS_HELPERS_TESTS_OK")
