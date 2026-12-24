#!/usr/bin/env python3
"""Controller integration tests for theme/settings/Settings.qml.

The production controller is loaded offscreen with tiny pure-QML stubs for the
two Plasma/Kirigami modules so every request is exercised through the real QML
state machine without touching live desktop configuration. Requires PySide6;
prints a skip marker and exits 0 when it is not installed (e.g. CI images).
"""
import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
CONTROLLER = ROOT / "theme" / "settings" / "Settings.qml"

try:
    import PySide6
    from PySide6.QtCore import Q_ARG, QCoreApplication, QMetaObject, QUrl
    from PySide6.QtGui import QGuiApplication
    from PySide6.QtQml import QQmlApplicationEngine, QQmlComponent, QJSValue
except Exception as exc:  # pragma: no cover - depends on optional test runtime
    print(f"SETTINGS_CONTROLLER_TESTS_SKIPPED (PySide6 unavailable: {exc})")
    sys.exit(1 if os.environ.get("NABIL_REQUIRE_UI_TESTS") else 0)


PROBE_DEFAULTS = {
    "settings_probe": "1",
    "version": "2.4.0",
    "cli": "1",
    "qml": "1",
    "python": "1",
    "accent": "1",
    "launcher_apps": "1",
    "component_hud": "1",
    "component_clock": "1",
    "component_media": "1",
    "component_controlcenter": "1",
    "component_launcher": "1",
    "state_file": "1",
    "state_dir": "1",
    "launcher_config": "1",
    "focus_tool": "1",
    "kreadconfig": "1",
    "systemsettings": "1",
    "settings_runner": "1",
    "baloo_plugin": "1",
    "baloo_service": "1",
    "baloo_status": "ok",
}


def probe_text(**overrides):
    values = dict(PROBE_DEFAULTS)
    values.update({k: str(v) for k, v in overrides.items()})
    return "\n".join(f"{key}={value}" for key, value in values.items()) + "\n"


NORMAL_STATE = "ember\nbalanced\noff\noff\noff\nfile:///home/test/Pictures/Wallpapers/ember%20dusk.png\n"
WALLPAPERS = (
    "Wallpapers in /home/test/Pictures/Wallpapers:\n"
    "  1. ember dusk.png ★ active\n"
    "  2. nordic-fjord.jpg\n"
)


def make_stub_modules(base):
    kirigami = base / "org" / "kde" / "kirigami"
    kirigami.mkdir(parents=True)
    (kirigami / "qmldir").write_text(
        "module org.kde.kirigami\n"
        "singleton Theme 1.0 Theme.qml\n"
        "singleton Units 1.0 Units.qml\n"
        "Icon 1.0 Icon.qml\n",
        encoding="utf-8",
    )
    (kirigami / "Theme.qml").write_text(
        'pragma Singleton\nimport QtQuick\nQtObject { property color highlightColor: "#FF3547" }\n',
        encoding="utf-8",
    )
    (kirigami / "Units.qml").write_text(
        "pragma Singleton\nimport QtQuick\nQtObject { property int longDuration: 400 }\n",
        encoding="utf-8",
    )
    (kirigami / "Icon.qml").write_text(
        'import QtQuick\nItem { property var source; property color color: "white"; property bool isMask: false }\n',
        encoding="utf-8",
    )
    support = base / "org" / "kde" / "plasma" / "plasma5support"
    support.mkdir(parents=True)
    (support / "qmldir").write_text(
        "module org.kde.plasma.plasma5support\nDataSource 1.0 DataSource.qml\n",
        encoding="utf-8",
    )
    (support / "DataSource.qml").write_text(
        """import QtQuick
Item {
    id: ds
    property string engine: ""
    property var connectedSources: []
    signal newData(string sourceName, var data)
    function connectSource(source) { ds.connectedSources.push(source) }
    function disconnectSource(source) {
        const index = ds.connectedSources.indexOf(source)
        if (index !== -1) ds.connectedSources.splice(index, 1)
    }
}
""",
        encoding="utf-8",
    )


def to_plain(value):
    if isinstance(value, QJSValue):
        return value.toVariant()
    return value


class Harness:
    def __init__(self, component):
        self.root = component.create()
        assert self.root is not None, "Settings.qml failed to instantiate"
        QCoreApplication.processEvents()

    def close(self):
        if self.root is not None:
            self.root.deleteLater()
            self.root = None
            QCoreApplication.processEvents()

    def prop(self, name):
        return to_plain(self.root.property(name))

    def active(self):
        value = self.prop("activeRequest")
        if isinstance(value, dict):
            return value
        if value is None:
            return None
        # A cleared QJSValue can still be an empty variant.
        return value if value else None

    def call(self, name, *args):
        ok = QMetaObject.invokeMethod(
            self.root,
            name,
            *[Q_ARG("QVariant", arg) for arg in args],
        )
        assert ok, f"Could not invoke controller function {name}"
        QCoreApplication.processEvents()

    def feed(self, code=0, out="", err="", source=None):
        request = self.active()
        assert request is not None, "No active request to answer"
        response_source = source if source is not None else request["source"]
        ok = QMetaObject.invokeMethod(
            self.root,
            "handleRunnerData",
            Q_ARG("QVariant", response_source),
            Q_ARG("QVariant", {"exit code": code, "stdout": out, "stderr": err}),
        )
        assert ok, "Could not invoke handleRunnerData"
        QCoreApplication.processEvents()

    def feed_stale(self, token, code=0, out="", err=""):
        request = self.active()
        prefix = request["command"] if request is not None else "stale"
        source = prefix + f" # nabil-settings-req={token} # nabil-settings-kind=stale"
        ok = QMetaObject.invokeMethod(
            self.root,
            "handleRunnerData",
            Q_ARG("QVariant", source),
            Q_ARG("QVariant", {"exit code": code, "stdout": out, "stderr": err}),
        )
        assert ok
        QCoreApplication.processEvents()

    def expect_active(self, kind):
        request = self.active()
        assert request is not None, f"Expected active {kind} request"
        assert request["kind"] == kind, f"Expected {kind}, got {request['kind']}"
        return request

    def load_normal(self):
        request = self.expect_active("probe")
        assert request["token"] == 1
        self.feed(0, probe_text())
        self.expect_active("ui-state")
        self.feed(0, NORMAL_STATE)
        self.expect_active("wallpapers")
        self.feed(0, WALLPAPERS)
        self.expect_active("snapshots")
        self.feed(0, "snap-one\n")
        self.expect_active("launcher-read")
        self.feed(0, "")
        self.expect_active("apps")
        self.feed(0, json.dumps([{"id": "app:kate.desktop", "title": "Kate"}]))
        assert self.active() is None
        assert self.prop("metaLoaded") is True
        assert self.prop("stateReady") is True
        assert self.prop("launcherLoaded") is True
        assert self.prop("wallpapersCount") == 2
        assert self.prop("snapshots") == ["snap-one"]


def new_harness(component):
    return Harness(component)


def test_initial_load_navigation_and_stale_response(component):
    h = new_harness(component)
    try:
        probe = h.expect_active("probe")
        # Stale/foreign response tokens never mutate confirmed state.
        h.feed_stale(probe["token"] + 100, 0, probe_text(cli="0"))
        assert h.prop("metaLoading") is True
        assert h.prop("metaLoaded") is False
        assert h.prop("cliAvailable") is False
        assert h.active()["token"] == probe["token"]

        h.feed(0, probe_text())
        assert h.prop("metaLoaded") is True
        assert h.prop("cliAvailable") is True
        assert h.prop("accentAvailable") is True
        assert h.prop("focusToolAvailable") is True
        assert h.prop("emberVersion") == "2.4.0"
        h.expect_active("ui-state")
        h.feed(0, NORMAL_STATE)
        h.expect_active("wallpapers")
        h.feed(0, WALLPAPERS)
        h.expect_active("snapshots")
        h.feed(0, "snap-one\n")
        h.expect_active("launcher-read")
        h.feed(0, "")
        h.expect_active("apps")
        h.feed(0, "[]")
        assert h.active() is None

        assert h.prop("activeTheme") == "ember"
        assert h.prop("activePerformance") == "balanced"
        assert h.prop("wallpaperName") == "ember dusk.png"
        assert h.prop("stateReady") is True
        assert h.prop("launcherError") == ""

        h.call("navigate", "launcher")
        assert h.prop("currentPage") == "launcher"
        h.call("navigate", "not-a-page")
        assert h.prop("currentPage") == "overview"

        # Once the queue is idle a stale response is ignored entirely.
        h.feed_stale(probe["token"], 0, "ice\nlow\non\non\noff\n")
        assert h.prop("activeTheme") == "ember"
        assert h.prop("activePerformance") == "balanced"
    finally:
        h.close()


def test_theme_pending_apply_failure_and_cancel(component):
    h = new_harness(component)
    try:
        h.load_normal()
        h.call("requestThemePreview", "nordic")
        assert h.prop("pendingTheme") == "nordic"
        assert h.active() is None
        h.call("cancelPendingTheme")
        assert h.prop("pendingTheme") == ""
        h.call("requestThemePreview", "nordic")
        h.call("applyPendingTheme")
        h.call("requestThemePreview", "ice")
        assert h.prop("pendingTheme") == "nordic", "busy controller must ignore new previews"
        assert h.prop("actionBusy") is True
        request = h.expect_active("theme")
        assert "theme 'nordic'" in request["command"]
        h.feed(0, "")
        assert h.prop("operationText") == "Confirming theme change…"
        h.expect_active("ui-state")
        h.feed(0, "nordic\nbalanced\noff\noff\noff\nfile:///home/test/Pictures/Wallpapers/ember%20dusk.png\n")
        assert h.prop("activeTheme") == "nordic"
        assert h.prop("pendingTheme") == ""
        assert h.prop("failedTheme") == ""
        assert h.prop("actionBusy") is False
        assert h.prop("actionNotice") == "Theme switched to Nordic."
        assert h.prop("actionNoticeIsError") is False

        # Command failure keeps the confirmed theme and marks the request failed.
        h.call("requestThemePreview", "ice")
        h.call("applyPendingTheme")
        h.expect_active("theme")
        h.feed(1, "", "nabil-os theme failed")
        assert h.prop("failedTheme") == "ice"
        assert h.prop("pendingTheme") == ""
        assert h.prop("activeTheme") == "nordic"
        assert h.prop("actionNoticeIsError") is True
        assert "Could not apply theme: nabil-os theme failed" in h.prop("actionNotice")
        h.expect_active("ui-state")
        h.feed(0, "nordic\nbalanced\noff\noff\noff\nfile:///home/test/Pictures/Wallpapers/ember%20dusk.png\n")
        assert h.prop("activeTheme") == "nordic"
        assert h.prop("failedTheme") == "ice"
        assert h.prop("actionBusy") is False

        # Exit 0 without a matching confirmed ui-state must not fake success.
        h.call("requestThemePreview", "minimal")
        h.call("applyPendingTheme")
        h.expect_active("theme")
        h.feed(0, "")
        h.expect_active("ui-state")
        h.feed(0, "nordic\nbalanced\noff\noff\noff\nfile:///home/test/Pictures/Wallpapers/ember%20dusk.png\n")
        assert h.prop("activeTheme") == "nordic"
        assert h.prop("failedTheme") == "minimal"
        assert h.prop("pendingTheme") == ""
        assert h.prop("actionNoticeIsError") is True
        assert "Could not confirm theme Minimal" in h.prop("actionNotice")
        assert h.prop("actionBusy") is False
    finally:
        h.close()


def test_performance_preview_apply_failure_and_busy_guard(component):
    h = new_harness(component)
    try:
        h.load_normal()
        h.call("requestPerformancePreview", "low")
        assert h.prop("pendingPerformance") == "low"
        h.call("cancelPendingPerformance")
        assert h.prop("pendingPerformance") == ""
        h.call("requestPerformancePreview", "low")
        h.call("applyPendingPerformance")
        h.call("requestFocus", True)
        assert h.prop("focusPending") is False, "other mutations must not queue while busy"
        request = h.expect_active("perf")
        assert "perf 'low'" in request["command"]
        h.feed(0, "")
        h.expect_active("ui-state")
        h.feed(0, "ember\nlow\noff\noff\noff\n")
        assert h.prop("activePerformance") == "low"
        assert h.prop("pendingPerformance") == ""
        assert h.prop("failedPerformance") == ""
        assert h.prop("actionNotice") == "Performance profile set to Low Resource."
        assert h.prop("actionBusy") is False

        h.call("requestPerformancePreview", "balanced")
        h.call("applyPendingPerformance")
        h.expect_active("perf")
        h.feed(1, "", "perf helper missing")
        assert h.prop("activePerformance") == "low"
        assert h.prop("failedPerformance") == "balanced"
        assert h.prop("actionNoticeIsError") is True
        assert "Could not apply performance profile: perf helper missing" in h.prop("actionNotice")
        h.expect_active("ui-state")
        h.feed(0, "ember\nlow\noff\noff\noff\n")
        assert h.prop("activePerformance") == "low"
        assert h.prop("failedPerformance") == "balanced"
    finally:
        h.close()


def test_desktop_modes_and_failed_confirmation(component):
    h = new_harness(component)
    try:
        h.load_normal()
        h.call("requestFocus", True)
        assert h.prop("focusPending") is True
        request = h.expect_active("focus")
        assert "focus on" in request["command"]
        h.feed(0, "")
        h.expect_active("ui-state")
        h.feed(0, "ember\nbalanced\non\noff\noff\n")
        assert h.prop("focusMode") is True
        assert h.prop("focusPending") is False
        assert h.prop("focusFailed") is False
        assert h.prop("actionNotice") == "Focus Mode enabled."

        h.call("requestGaming", True)
        request = h.expect_active("gaming")
        assert "gaming on" in request["command"]
        h.feed(1, "", "gaming failed")
        assert h.prop("gamingMode") is False
        assert h.prop("gamingPending") is False
        assert h.prop("gamingFailed") is True
        assert "Could not update Gaming Mode: gaming failed" in h.prop("actionNotice")
        h.expect_active("ui-state")
        h.feed(0, "ember\nbalanced\non\noff\noff\n")
        assert h.prop("gamingMode") is False
        assert h.prop("gamingFailed") is True
        assert h.prop("actionBusy") is False

        # Unconfirmed focus change keeps the last confirmed value.
        h.call("requestFocus", False)
        h.expect_active("focus")
        h.feed(0, "")
        h.expect_active("ui-state")
        h.feed(0, "ember\nbalanced\non\noff\noff\n")
        assert h.prop("focusMode") is True
        assert h.prop("focusPending") is False
        assert h.prop("focusFailed") is True
        assert "Focus Mode could not be confirmed" in h.prop("actionNotice")
    finally:
        h.close()


def test_wallpaper_accent_and_safe_appearance_reset(component):
    h = new_harness(component)
    try:
        h.load_normal()
        h.call("requestWallpaperSelected", 2)
        request = h.expect_active("wallpaper")
        assert "wallpaper 2" in request["command"]
        h.feed(0, "")
        h.expect_active("ui-state")
        h.feed(0, "ember\nbalanced\noff\noff\noff\nfile:///home/test/Pictures/Wallpapers/nordic-fjord.jpg\n")
        h.expect_active("wallpapers")
        h.feed(0, "Wallpapers in /x:\n  1. ember dusk.png\n  2. nordic-fjord.jpg ★ active\n")
        assert h.prop("wallpaperName") == "nordic-fjord.jpg"
        assert h.prop("actionNotice") == "Wallpaper switched to nordic-fjord.jpg."
        assert h.prop("actionBusy") is False

        # Invalid indexes never issue a command.
        h.call("requestWallpaperSelected", 99)
        h.call("requestWallpaperSelected", 0)
        assert h.active() is None

        h.call("requestAccentToggle", True)
        request = h.expect_active("accent")
        assert "accent auto" in request["command"]
        h.feed(0, "")
        h.expect_active("ui-state")
        h.feed(0, "ember\nbalanced\noff\noff\non\nfile:///home/test/Pictures/Wallpapers/nordic-fjord.jpg\n")
        assert h.prop("automaticAccent") is True
        assert h.prop("actionNotice") == "Accent now follows the wallpaper."

        h.call("requestAccentReset")
        request = h.expect_active("accent")
        assert "accent reset" in request["command"]
        h.feed(0, "")
        h.expect_active("ui-state")
        h.feed(0, "ember\nbalanced\noff\noff\non\nfile:///home/test/Pictures/Wallpapers/nordic-fjord.jpg\n")
        assert h.prop("actionNotice") == "Saved wallpaper accent override cleared and resampled."

        # Safe reset uses theme ember + accent off only; wallpapers stay untouched.
        h.call("requestAppearanceReset")
        theme_request = h.expect_active("theme")
        assert "theme ember" in theme_request["command"]
        h.feed(0, "")
        accent_request = h.expect_active("accent")
        assert "accent off" in accent_request["command"]
        assert "wallpaper" not in accent_request["command"]
        h.feed(0, "")
        h.expect_active("ui-state")
        h.feed(0, "ember\nbalanced\noff\noff\noff\nfile:///home/test/Pictures/Wallpapers/nordic-fjord.jpg\n")
        assert h.prop("activeTheme") == "ember"
        assert h.prop("automaticAccent") is False
        assert h.prop("wallpaperName") == "nordic-fjord.jpg"
        assert "Wallpapers were not modified" in h.prop("actionNotice")
        assert h.prop("actionBusy") is False
    finally:
        h.close()


def test_launcher_shared_config_verify_conflict_and_failures(component):
    h = new_harness(component)
    try:
        h.load_normal()
        h.call("requestLauncherHistory", False)
        write = h.expect_active("launcher-write")
        assert 'flock -w 3 "$lock"' in write["command"]
        assert '${cfg}.nabil.lock' in write["command"]
        assert "--group Launcher --key state --type string" in write["command"]
        expected_payload = json.dumps(
            {"version": 1, "pinned": [], "history": [], "historyEnabled": False},
            separators=(",", ":"),
        )
        assert expected_payload in write["command"]
        h.feed(0, "NABIL_LAUNCHER_SAVED")
        verify = h.expect_active("launcher-read")
        assert "kreadconfig6" in verify["command"]
        h.feed(0, expected_payload)
        assert h.prop("launcherHistoryEnabled") is False
        assert h.prop("actionNotice") == "Launch history disabled."
        assert h.prop("actionBusy") is False

        # Concurrent change returns exit 3 + current config; controller merges and retries.
        h.call("requestLauncherPin", "app:kate.desktop", True)
        h.expect_active("launcher-write")
        concurrent = json.dumps(
            {
                "version": 1,
                "pinned": ["app:dolphin.desktop"],
                "history": [{"id": "app:kate.desktop", "count": 2, "lastUsed": 123}],
                "historyEnabled": False,
            },
            separators=(",", ":"),
        )
        h.feed(3, "NABIL_LAUNCHER_CONFLICT\n" + concurrent, "")
        assert h.prop("operationText") == "Launcher changed elsewhere; merging and retrying…"
        retry = h.expect_active("launcher-write")
        assert concurrent in retry["command"]
        merged = json.dumps(
            {
                "version": 1,
                "pinned": ["app:dolphin.desktop", "app:kate.desktop"],
                "history": [{"id": "app:kate.desktop", "count": 2, "lastUsed": 123}],
                "historyEnabled": False,
            },
            separators=(",", ":"),
        )
        assert merged in retry["command"]
        h.feed(0, "NABIL_LAUNCHER_SAVED")
        h.expect_active("launcher-read")
        h.feed(0, merged)
        assert "app:dolphin.desktop" in h.prop("launcherPinned")
        assert "app:kate.desktop" in h.prop("launcherPinned")
        assert h.prop("launcherHistoryEnabled") is False
        assert h.prop("actionNotice").startswith("Pinned app:kate.desktop.")
        assert h.prop("actionBusy") is False

        # Invalid IDs and overflow are rejected locally.
        h.call("requestLauncherPin", "file:/etc/passwd", True)
        h.call("requestLauncherPin", "action:not-real", True)
        assert h.active() is None

        # Three conflicts exhaust retries with an explicit error and resync.
        h.call("requestLauncherClearHistory")
        h.expect_active("launcher-write")
        h.feed(3, "NABIL_LAUNCHER_CONFLICT\n" + merged)
        h.expect_active("launcher-write")
        h.feed(3, "NABIL_LAUNCHER_CONFLICT\n" + merged)
        h.expect_active("launcher-write")
        h.feed(3, "NABIL_LAUNCHER_CONFLICT\n" + merged)
        assert "could not be saved safely" in h.prop("actionNotice")
        assert h.prop("actionNoticeIsError") is True
        h.expect_active("launcher-read")
        h.feed(0, merged)
        assert h.prop("actionBusy") is False

        # Write failure is explicit.
        h.call("requestLauncherHistory", True)
        h.expect_active("launcher-write")
        h.feed(1, "", "kwriteconfig6 failed")
        assert "kwriteconfig6 failed" in h.prop("actionNotice")
        assert h.prop("actionNoticeIsError") is True
        h.expect_active("launcher-read")
        h.feed(0, merged)
        assert h.prop("actionBusy") is False

        # Malformed config is reported, not replaced with fake defaults.
        h.call("reloadLauncher")
        h.expect_active("probe")
        h.feed(0, probe_text())
        h.expect_active("launcher-read")
        h.feed(0, "{not valid json")
        assert h.prop("launcherLoaded") is False
        assert "not valid JSON" in h.prop("launcherError")
        h.expect_active("apps")
        h.feed(0, "[]")
        assert h.active() is None
    finally:
        h.close()


def test_launcher_real_cas_and_kconfig_roundtrip(component):
    if not (shutil.which("kreadconfig6") and shutil.which("kwriteconfig6")):
        print("SETTINGS_CONTROLLER_CAS_SKIPPED (kreadconfig6/kwriteconfig6 unavailable)")
        if os.environ.get("NABIL_REQUIRE_UI_TESTS"):
            sys.exit(1)
        return
    temp_home = pathlib.Path(tempfile.mkdtemp(prefix="nabil-settings-cas-"))
    try:
        env = os.environ.copy()
        env.update(
            {
                "HOME": str(temp_home),
                "XDG_CONFIG_HOME": str(temp_home / ".config"),
                "XDG_STATE_HOME": str(temp_home / ".state"),
            }
        )
        config_dir = temp_home / ".config"
        config_dir.mkdir(parents=True)
        config_path = config_dir / "nabil-ember-launcherrc"

        def kwrite(payload):
            subprocess.run(
                [
                    "kwriteconfig6", "--file", str(config_path),
                    "--group", "Launcher", "--key", "state", "--type", "string", payload,
                ],
                env=env,
                check=True,
                capture_output=True,
                text=True,
            )

        def kread():
            result = subprocess.run(
                ["kreadconfig6", "--file", str(config_path), "--group", "Launcher", "--key", "state"],
                env=env,
                check=True,
                capture_output=True,
                text=True,
            )
            return result.stdout

        initial = json.dumps(
            {
                "version": 1,
                "pinned": ["action:settings"],
                "history": [{"id": "app:kate.desktop", "count": 4, "lastUsed": 9}],
                "historyEnabled": True,
            },
            separators=(",", ":"),
        )
        kwrite(initial)

        def run_active(request):
            result = subprocess.run(
                ["bash", "-c", request["command"]],
                env=env,
                capture_output=True,
                text=True,
                timeout=10,
            )
            return result.returncode, result.stdout, result.stderr

        h = new_harness(component)
        try:
            h.expect_active("probe")
            h.feed(0, probe_text())
            h.expect_active("ui-state")
            h.feed(0, NORMAL_STATE)
            h.expect_active("wallpapers")
            h.feed(0, WALLPAPERS)
            h.expect_active("snapshots")
            h.feed(0, "snap-one\n")
            launcher_read = h.expect_active("launcher-read")
            code, out, err = run_active(launcher_read)
            assert code == 0, (code, err)
            assert json.loads(out)["pinned"] == ["action:settings"]
            h.feed(code, out, err)
            h.expect_active("apps")
            h.feed(0, "[]")

            # Another writer wins the race after Settings loaded its snapshot.
            h.call("requestLauncherPin", "app:kate.desktop", True)
            first_write = h.expect_active("launcher-write")
            concurrent = json.dumps(
                {
                    "version": 1,
                    "pinned": ["action:settings", "action:perf:low"],
                    "history": [],
                    "historyEnabled": True,
                },
                separators=(",", ":"),
            )
            kwrite(concurrent)
            code, out, err = run_active(first_write)
            assert code == 3, (code, out, err)
            assert out.startswith("NABIL_LAUNCHER_CONFLICT\n")
            h.feed(code, out, err)

            retry = h.expect_active("launcher-write")
            code, out, err = run_active(retry)
            assert code == 0, (code, out, err)
            assert out == "NABIL_LAUNCHER_SAVED"
            h.feed(code, out, err)
            verify = h.expect_active("launcher-read")
            code, out, err = run_active(verify)
            assert code == 0, (code, err)
            saved = json.loads(out)
            assert saved["pinned"] == ["action:settings", "action:perf:low", "app:kate.desktop"]
            assert saved["historyEnabled"] is True
            h.feed(code, out, err)

            stored = json.loads(kread())
            assert stored == saved
            assert h.prop("launcherRaw") == json.dumps(saved, separators=(",", ":"))
            assert h.prop("actionNotice").startswith("Pinned app:kate.desktop.")
            assert (config_dir / "nabil-ember-launcherrc.nabil.lock").exists()
        finally:
            h.close()
    finally:
        shutil.rmtree(temp_home, ignore_errors=True)


def test_backup_and_restore_safeguards(component):
    h = new_harness(component)
    try:
        h.load_normal()
        h.call("requestBackup", "bad name")
        assert h.prop("actionNoticeIsError") is True
        assert h.active() is None
        h.call("requestBackup", "  demo-1 ")
        request = h.expect_active("backup")
        assert request["command"].endswith("backup 'demo-1'")
        assert h.prop("actionBusy") is True
        h.feed(0, "Backup saved to /tmp/snapshots/demo-1\n")
        assert h.prop("actionNotice") == "Backup saved to /tmp/snapshots/demo-1"
        assert h.prop("actionBusy") is False
        h.expect_active("snapshots")
        h.feed(0, "demo-1\nsnap-one\n")
        assert h.prop("snapshots") == ["demo-1", "snap-one"]

        h.call("requestBackup", "")
        request = h.expect_active("backup")
        assert request["command"].endswith("backup")
        h.feed(1, "", "disk full")
        assert h.prop("actionNotice") == "Could not create backup: disk full"
        assert h.prop("actionNoticeIsError") is True
        assert h.prop("actionBusy") is False
        assert h.active() is None

        # Restore requires explicit confirmation and a currently listed snapshot.
        h.call("requestRestore", "snap-one", False)
        assert "Confirm that restoration" in h.prop("actionNotice")
        assert h.active() is None
        h.call("requestRestore", "missing", True)
        assert "no longer in the backup list" in h.prop("actionNotice")
        assert h.active() is None
        h.call("requestRestore", "../escape", True)
        assert "Select a valid snapshot" in h.prop("actionNotice")
        assert h.active() is None

        h.call("requestRestore", "snap-one", True)
        request = h.expect_active("restore")
        assert request["command"].endswith("restore 'snap-one'")
        h.feed(1, "", "restore failed safely")
        assert h.prop("actionNotice") == "Could not restore snapshot: restore failed safely"
        assert h.prop("actionNoticeIsError") is True
        h.expect_active("ui-state")
        h.feed(0, NORMAL_STATE)
        h.expect_active("wallpapers")
        h.feed(0, WALLPAPERS)
        h.expect_active("snapshots")
        h.feed(0, "demo-1\nsnap-one\n")
        assert h.prop("actionBusy") is False

        h.call("requestRestore", "snap-one", True)
        h.expect_active("restore")
        h.feed(0, "Snapshot restored. Log out and back in.\n")
        assert h.prop("actionNotice").startswith("Snapshot restored. Log out and back in")
        h.expect_active("ui-state")
        h.feed(0, NORMAL_STATE)
        h.expect_active("wallpapers")
        h.feed(0, WALLPAPERS)
        h.expect_active("snapshots")
        h.feed(1, "", "list failed")
        assert h.prop("snapshotsError") == "list failed"
        assert h.prop("actionBusy") is False
    finally:
        h.close()


def test_missing_capabilities_probe_failure_and_config_errors(component):
    h = new_harness(component)
    try:
        h.expect_active("probe")
        h.feed(0, probe_text(cli="0", accent="0", launcher_apps="0", focus_tool="0"))
        assert h.prop("metaLoaded") is True
        assert h.prop("cliAvailable") is False
        assert h.prop("accentAvailable") is False
        assert h.prop("focusToolAvailable") is False
        assert "nabil-os CLI is unavailable" in h.prop("stateError")
        assert "nabil-os CLI is unavailable" in h.prop("wallpapersError")
        assert "nabil-os CLI is unavailable" in h.prop("snapshotsError")
        assert h.prop("stateLoading") is False
        assert h.prop("wallpapersLoading") is False
        assert h.prop("snapshotsLoading") is False
        assert h.prop("launcherAppsError") != ""
        # Only launcher-read runs; no CLI/apps commands are queued.
        h.expect_active("launcher-read")
        h.feed(0, "")
        assert h.active() is None
        assert h.prop("launcherLoaded") is True
        h.call("requestThemePreview", "ice")
        h.call("applyPendingTheme")
        h.call("requestAppearanceReset")
        h.call("requestFocus", True)
        h.call("requestBackup", "demo")
        assert h.active() is None
        assert h.prop("pendingTheme") == ""
        assert h.prop("actionBusy") is False
    finally:
        h.close()

    h = new_harness(component)
    try:
        h.expect_active("probe")
        h.feed(1, "", "probe exploded")
        assert h.prop("metaLoading") is False
        assert h.prop("metaLoaded") is False
        assert h.prop("metaError") == "probe exploded"
        assert h.prop("cliAvailable") is False
        assert h.prop("stateReady") is False
        assert h.prop("stateError") == "probe exploded"
        h.expect_active("launcher-read")
        h.feed(0, "")
        assert h.active() is None
    finally:
        h.close()

    h = new_harness(component)
    try:
        h.expect_active("probe")
        h.feed(0, probe_text())
        h.expect_active("ui-state")
        h.feed(0, "ember\nbalanced\nmaybe\noff\noff\n")
        assert h.prop("stateReady") is False
        assert h.prop("stateLoading") is False
        assert "Unexpected session flag" in h.prop("stateError")
        assert h.prop("activeTheme") == ""
        h.expect_active("wallpapers")
        h.feed(0, WALLPAPERS)
        h.expect_active("snapshots")
        h.feed(0, "No snapshots found in /tmp/snapshots\n")
        assert h.prop("snapshotsEmpty") is True
        assert h.prop("snapshotsCount") == 0
        h.expect_active("launcher-read")
        h.feed(0, "")
        h.expect_active("apps")
        h.feed(0, "{bad catalog")
        assert h.prop("launcherAppsLoaded") is False
        assert h.prop("launcherAppsError") != ""
    finally:
        h.close()

    # A failed refresh with existing confirmed state must report an error.
    h = new_harness(component)
    try:
        h.load_normal()
        h.call("requestState", None)
        h.expect_active("ui-state")
        h.feed(1, "", "state broke")
        assert h.prop("stateReady") is True
        assert h.prop("activeTheme") == "ember"
        assert h.prop("actionNotice") == "Could not refresh confirmed state: state broke"
        assert h.prop("actionNoticeIsError") is True
    finally:
        h.close()


def main():
    # Isolate the whole process before QGuiApplication starts.
    work = pathlib.Path(tempfile.mkdtemp(prefix="nabil-settings-controller-"))
    stub_dir = work / "qml-stubs"
    make_stub_modules(stub_dir)
    home = work / "home"
    home.mkdir()
    os.environ.pop("QML_IMPORT_PATH", None)
    os.environ["QT_QPA_PLATFORM"] = "offscreen"
    os.environ["HOME"] = str(home)
    os.environ["XDG_CONFIG_HOME"] = str(home / ".config")
    os.environ["XDG_STATE_HOME"] = str(home / ".state")
    os.environ["XDG_CACHE_HOME"] = str(home / ".cache")
    pyqt = pathlib.Path(PySide6.__file__).resolve().parent / "Qt"
    os.environ["QT_PLUGIN_PATH"] = str(pyqt / "plugins")

    app = QGuiApplication([])
    engine = QQmlApplicationEngine()
    for path in (pyqt / "qml", stub_dir, ROOT / "theme"):
        engine.addImportPath(str(path))
    component = QQmlComponent(engine, QUrl.fromLocalFile(str(CONTROLLER)))
    if component.status() != QQmlComponent.Status.Ready:
        raise SystemExit(f"Settings.qml failed to compile:\n{component.errorString()}")

    tests = [
        test_initial_load_navigation_and_stale_response,
        test_theme_pending_apply_failure_and_cancel,
        test_performance_preview_apply_failure_and_busy_guard,
        test_desktop_modes_and_failed_confirmation,
        test_wallpaper_accent_and_safe_appearance_reset,
        test_launcher_shared_config_verify_conflict_and_failures,
        test_launcher_real_cas_and_kconfig_roundtrip,
        test_backup_and_restore_safeguards,
        test_missing_capabilities_probe_failure_and_config_errors,
    ]
    for test in tests:
        test(component)
        print(f"ok: {test.__name__}")
    del app
    shutil.rmtree(work, ignore_errors=True)
    print("SETTINGS_CONTROLLER_TESTS_OK")


if __name__ == "__main__":
    main()
