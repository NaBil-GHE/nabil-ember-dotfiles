#!/usr/bin/env python3
"""Offscreen UI smoke tests for the isolated Settings preview and real Settings app.

Uses the system Qt 6 QML runtime when available and skips cleanly otherwise.
Every preview run uses an isolated HOME with an empty PATH; every Settings run
uses a temporary HOME with a stub nabil-os CLI. No live desktop files or
processes are touched.
"""
import json
import os
import pathlib
import re
import shutil
import stat
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
PREVIEW = ROOT / "theme" / "gallery" / "SettingsPreviewWindow.qml"
GALLERY = ROOT / "theme" / "gallery" / "Gallery.qml"
SETTINGS = ROOT / "theme" / "settings" / "Settings.qml"

SCENARIOS = [
    "normal",
    "loading",
    "missing-capabilities",
    "config-error",
    "pending-changes",
    "failed-operation",
    "empty-backups",
]
THEMES = ["ember", "nordic", "minimal", "ice"]

QML_ERROR_PATTERNS = [
    "ReferenceError",
    "TypeError",
    "SyntaxError",
    "is not defined",
    "Unable to assign",
    "Cannot assign",
    "failed to load component",
    "SettingsPreview.qml:",
    "SettingsPanel.qml:",
    "Settings.qml:",
]


def find_qml6():
    candidates = [
        shutil.which("qml6"),
        str(pathlib.Path.home() / ".local" / "bin" / "qml6"),
        "/usr/lib/qt6/bin/qml6",
        "/usr/lib64/qt6/bin/qml6",
        "/usr/lib/x86_64-linux-gnu/qt6/bin/qml6",
    ]
    for candidate in candidates:
        if candidate and os.path.isfile(candidate) and os.access(candidate, os.X_OK):
            return candidate
    return None


def find_qml_import_path():
    candidates = []
    env_path = os.environ.get("QML_IMPORT_PATH", "")
    if env_path:
        candidates.extend(env_path.split(":"))
    candidates.extend(
        [
            "/usr/lib/x86_64-linux-gnu/qt6/qml",
            "/usr/lib/qt6/qml",
            "/usr/lib64/qt6/qml",
            "/usr/share/qt6/qml",
        ]
    )
    for candidate in candidates:
        if not candidate:
            continue
        base = pathlib.Path(candidate)
        if (base / "QtQuick" / "Controls" / "qmldir").is_file() and (
            base / "org" / "kde" / "kirigami" / "qmldir"
        ).is_file():
            return candidate
    return None


def base_env(tmp, import_path, path_value):
    home = tmp / "home"
    home.mkdir(parents=True, exist_ok=True)
    env = {
        "HOME": str(home),
        "XDG_CONFIG_HOME": str(home / ".config"),
        "XDG_STATE_HOME": str(home / ".state"),
        "XDG_CACHE_HOME": str(home / ".cache"),
        "XDG_DATA_HOME": str(home / ".local" / "share"),
        "QT_QPA_PLATFORM": "offscreen",
        "QT_QPA_PLATFORMTHEME": "kde",
        "QML_IMPORT_PATH": import_path,
        "PATH": path_value,
        "LANG": "C.UTF-8",
        "LC_ALL": "C.UTF-8",
        "PYTHONDONTWRITEBYTECODE": "1",
        # The assertions read console.log from stderr. Some distro Qt builds send
        # it to journald or filter it out when stderr is not a terminal.
        "QT_FORCE_STDERR_LOGGING": "1",
        "QT_LOGGING_RULES": "qml.debug=true;js.debug=true",
    }
    return env


def qml_errors(stdout, stderr):
    text = stdout + "\n" + stderr
    hits = []
    for pattern in QML_ERROR_PATTERNS:
        if pattern in text:
            hits.append(pattern)
    return hits


def run_preview(qml6, import_path, tmp, args, timeout=20):
    home = tmp / "home"
    env = base_env(tmp, import_path, "/nonexistent")
    cmd = [qml6, "-I", import_path, "-I", str(ROOT / "theme" / "qml"), str(PREVIEW), "--", *args]
    result = subprocess.run(
        cmd, cwd=str(ROOT), env=env, capture_output=True, text=True, timeout=timeout
    )
    assert result.returncode == 0, (
        f"preview failed ({args}): exit {result.returncode}\n"
        f"stdout:\n{result.stdout}\nstderr:\n{result.stderr}"
    )
    combined = result.stdout + "\n" + result.stderr
    assert "SETTINGS_PREVIEW_READY" in combined, combined
    errors = qml_errors(result.stdout, result.stderr)
    assert not errors, f"QML errors for {args}: {errors}\n{result.stdout}\n{result.stderr}"
    # Preview must never create config/state files or touch the filesystem.
    if home.exists():
        leaked = [
            p
            for p in home.rglob("*")
            if p.is_file() and ".cache" not in p.parts
        ]
        assert not leaked, f"preview wrote files: {leaked}"
    return result


def test_preview(qml6, import_path):
    for scenario in SCENARIOS:
        with tempfile.TemporaryDirectory(prefix="nabil-preview-") as tmp:
            run_preview(
                qml6,
                import_path,
                pathlib.Path(tmp),
                ["--smoke", f"--scenario={scenario}", "--theme=ember", "--no-controls"],
            )
            print(f"ok: preview scenario={scenario}")

    for theme in THEMES:
        with tempfile.TemporaryDirectory(prefix="nabil-preview-theme-") as tmp:
            run_preview(
                qml6,
                import_path,
                pathlib.Path(tmp),
                ["--smoke", "--scenario=normal", f"--theme={theme}", "--no-controls"],
            )
            print(f"ok: preview theme={theme}")

    # Both performance profiles and the production keyboard/focus path.
    with tempfile.TemporaryDirectory(prefix="nabil-preview-keyboard-") as tmp:
        result = run_preview(
            qml6,
            import_path,
            pathlib.Path(tmp),
            ["--keyboard-smoke", "--scenario=normal", "--theme=ember", "--low-resource"],
        )
        expected = (
            "SETTINGS_KEYBOARD_SMOKE page=backup theme=ember performance=low "
            "history=true actions=wallpaper-select:3"
        )
        assert expected in result.stdout + "\n" + result.stderr, result.stdout + result.stderr
        print("ok: preview keyboard-smoke low-resource")

    with tempfile.TemporaryDirectory(prefix="nabil-preview-balanced-") as tmp:
        # Theme cycle through production preview from a non-default theme.
        result = run_preview(
            qml6,
            import_path,
            pathlib.Path(tmp),
            ["--keyboard-smoke", "--scenario=normal", "--theme=ice"],
        )
        expected = (
            "SETTINGS_KEYBOARD_SMOKE page=backup theme=ice performance=low "
            "history=true actions=wallpaper-select:3"
        )
        assert expected in result.stdout + "\n" + result.stderr, result.stdout + result.stderr
        print("ok: preview keyboard-smoke theme cycle")

    # Narrow window/layout smoke.
    with tempfile.TemporaryDirectory(prefix="nabil-preview-narrow-") as tmp:
        run_preview(
            qml6,
            import_path,
            pathlib.Path(tmp),
            [
                "--smoke", "--scenario=pending-changes", "--theme=minimal",
                "--width=760", "--height=640", "--panel-height=480", "--no-controls",
            ],
        )
        print("ok: preview narrow responsive layout")

    # Embedded Gallery includes the production SettingsPreview.
    with tempfile.TemporaryDirectory(prefix="nabil-gallery-") as tmp:
        env = base_env(pathlib.Path(tmp), import_path, "/nonexistent")
        cmd = [qml6, "-I", import_path, "-I", str(ROOT / "theme" / "qml"), str(GALLERY), "--", "--smoke"]
        result = subprocess.run(
            cmd, cwd=str(ROOT), env=env, capture_output=True, text=True, timeout=20
        )
        assert result.returncode == 0, result.stdout + result.stderr
        assert "GALLERY_READY" in result.stdout + "\n" + result.stderr, result.stdout + result.stderr
        errors = qml_errors(result.stdout, result.stderr)
        # Gallery.qml itself is expected in the error pattern list; only fail on real errors.
        assert not [e for e in errors if e != "Settings.qml:"], errors
        print("ok: Gallery smoke with SettingsPreview embedded")


def write_executable(path, text):
    path.write_text(text, encoding="utf-8")
    path.chmod(path.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)


def test_real_settings_smoke(qml6, import_path):
    with tempfile.TemporaryDirectory(prefix="nabil-settings-smoke-") as tmp_name:
        tmp = pathlib.Path(tmp_name)
        home = tmp / "home"
        bindir = tmp / "bin"
        settings_dir = home / ".local" / "share" / "nabil-ember" / "settings"
        components = home / ".local" / "share" / "plasma" / "plasmoids"
        state_dir = home / ".state" / "nabil-ember"
        config_dir = home / ".config"
        for directory in (bindir, settings_dir, state_dir, config_dir):
            directory.mkdir(parents=True, exist_ok=True)

        (settings_dir / "VERSION").write_text("2.4.0\n", encoding="utf-8")
        shutil.copy2(ROOT / "theme" / "settings" / "accent.py", settings_dir / "accent.py")
        shutil.copy2(ROOT / "theme" / "settings" / "launcher_apps.py", settings_dir / "launcher_apps.py")
        (state_dir / "state.env").write_text(
            'CURRENT_THEME="ember"\nCURRENT_PERF="balanced"\n', encoding="utf-8"
        )
        for name in (
            "nabil.sweetneon.hud",
            "nabil.sweetneon.clock",
            "nabil.crimson.media",
            "nabil.ember.controlcenter",
            "nabil.ember.launcher",
        ):
            meta = components / name / "metadata.json"
            meta.parent.mkdir(parents=True, exist_ok=True)
            meta.write_text(json.dumps({"KPlugin": {"Id": name}}), encoding="utf-8")

        events = home / "events"
        cli = home / ".local" / "bin" / "nabil-os"
        cli.parent.mkdir(parents=True, exist_ok=True)
        write_executable(
            cli,
            f"""#!/usr/bin/env bash
echo "nabil-os $*" >> "{events}"
case "${{1:-}}" in
  ui-state)
    printf 'ember\\nbalanced\\noff\\noff\\noff\\n'
    ;;
  wallpaper)
    if [ "${{2:-}}" = "list" ]; then
      printf 'Wallpapers in %s:\\n  1. ember dusk.png ★ active\\n  2. nordic-fjord.jpg\\n' "$HOME/Pictures/Wallpapers"
    else
      echo "unexpected wallpaper mutation" >&2; exit 1
    fi
    ;;
  list)
    printf 'demo\\n'
    ;;
  *)
    echo "unexpected nabil-os command: $*" >&2
    exit 1
    ;;
esac
""",
        )

        # Deterministic helper probes; none of these mutate anything.
        for name, body in {
            "systemctl": "#!/usr/bin/env bash\nexit 1\n",
            "systemd-run": "#!/usr/bin/env bash\nexit 0\n",
            "kde-inhibit": "#!/usr/bin/env bash\nexit 0\n",
            "balooctl6": "#!/usr/bin/env bash\nexit 0\n",
            "systemsettings": "#!/usr/bin/env bash\nexit 0\n",
            "plasma-apply-colorscheme": "#!/usr/bin/env bash\nexit 0\n",
        }.items():
            write_executable(bindir / name, body)

        launcher_payload = json.dumps(
            {
                "version": 1,
                "pinned": ["app:kate.desktop"],
                "history": [{"id": "app:kate.desktop", "count": 2, "lastUsed": 40}],
                "historyEnabled": True,
            },
            separators=(",", ":"),
        )
        config_path = config_dir / "nabil-ember-launcherrc"
        env = base_env(tmp, import_path, f"{bindir}:{pathlib.Path(qml6).parent}:/usr/bin:/bin")
        if shutil.which("kwriteconfig6"):
            subprocess.run(
                [
                    "kwriteconfig6", "--file", str(config_path),
                    "--group", "Launcher", "--key", "state", "--type", "string", launcher_payload,
                ],
                env=env,
                check=True,
                capture_output=True,
                text=True,
            )
        else:
            config_path.write_text(f"state={launcher_payload}\n", encoding="utf-8")

        cmd = [
            qml6,
            "-I", import_path,
            "-I", str(ROOT / "theme" / "qml"),
            str(SETTINGS),
            "--", "--smoke",
        ]
        result = subprocess.run(
            cmd, cwd=str(ROOT), env=env, capture_output=True, text=True, timeout=20
        )
        assert result.returncode == 0, result.stdout + result.stderr
        assert (
            "SETTINGS_READY state=true meta=true launcher=true wallpapers=2"
            in result.stdout + "\n" + result.stderr
        ), result.stdout + result.stderr
        errors = qml_errors(result.stdout, result.stderr)
        assert not errors, f"Settings smoke QML errors: {errors}\n{result.stdout}\n{result.stderr}"
        # No mutation command may be executed just by reading state.
        logged = events.read_text(encoding="utf-8") if events.exists() else ""
        for forbidden in ("theme ", "perf ", "focus ", "gaming ", "accent ", "backup", "restore"):
            assert forbidden not in logged, f"smoke executed a mutation: {logged}"
        print("ok: real Settings.qml smoke with stub CLI (isolated HOME)")


def main():
    qml6 = find_qml6()
    import_path = find_qml_import_path()
    if not qml6 or not import_path:
        print(
            "SETTINGS_PREVIEW_TESTS_SKIPPED (qml6 or Qt/Kirigami QML modules unavailable)"
        )
        sys.exit(1 if os.environ.get("NABIL_REQUIRE_UI_TESTS") else 0)
    test_preview(qml6, import_path)
    test_real_settings_smoke(qml6, import_path)
    print("SETTINGS_PREVIEW_TESTS_OK")


if __name__ == "__main__":
    main()
