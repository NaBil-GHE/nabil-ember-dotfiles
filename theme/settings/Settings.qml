pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import org.kde.plasma.plasma5support as Support
import "../qml/NabilEmber"
import "../qml/NabilSettings"
import "../qml/NabilSettings/settingsLogic.js" as Logic
import "../qml/NabilLauncher/launcherSearch.js" as Search

// Ember Settings v2 controller. Presentation lives in ../qml/NabilSettings and
// is mock-only previewable. This file owns confirmed state, request sequencing,
// CLI communication and persistence. Every command is one-shot (no polling)
// and every mutation is confirmed by re-reading `nabil-os ui-state` or the
// launcher config before the controller reports success.
ApplicationWindow {
    id: app

    width: 1100
    height: 780
    minimumWidth: 560
    minimumHeight: 480
    visible: true
    title: "Ember Settings"
    color: EmberTokens.backgroundBase
    font.family: EmberTokens.fontUi

    // ---------------------------------------------------------------------
    // Presentation state
    // ---------------------------------------------------------------------
    property string currentPage: "overview"
    property string emberVersion: ""
    property bool metaLoading: true
    property bool metaLoaded: false
    property string metaError: ""
    property var capabilities: ({})
    property var components: ({})
    property var configStatus: ({})
    property var providers: []
    property bool cliAvailable: false
    property bool accentAvailable: false
    property bool focusToolAvailable: false

    property bool stateLoading: true
    property bool stateReady: false
    property string stateError: ""
    property string activeTheme: ""
    property string activePerformance: ""
    property string wallpaperUrl: ""
    property string wallpaperName: ""
    property bool focusMode: false
    property bool gamingMode: false
    property bool automaticAccent: false

    property string pendingTheme: ""
    property string failedTheme: ""
    property string pendingPerformance: ""
    property string failedPerformance: ""
    property bool focusPending: false
    property bool gamingPending: false
    property bool focusFailed: false
    property bool gamingFailed: false

    property bool actionBusy: false
    property string busyKind: ""
    property string operationText: ""
    property string actionNotice: ""
    property bool actionNoticeIsError: false

    property var wallpapers: []
    property bool wallpapersLoading: false
    property bool wallpapersEmpty: false
    property string wallpapersError: ""
    property int wallpapersCount: -1

    property bool launcherLoaded: false
    property bool launcherLoading: false
    property string launcherError: ""
    property bool launcherHistoryEnabled: true
    property var launcherPinned: []
    property var launcherHistory: []
    property int launcherHistoryCount: 0
    property var launcherApps: []
    property bool launcherAppsLoading: false
    property bool launcherAppsLoaded: false
    property string launcherAppsError: ""

    property var snapshots: []
    property bool snapshotsLoading: false
    property bool snapshotsEmpty: false
    property string snapshotsError: ""
    property int snapshotsCount: -1

    // Internal confirmed persistence helpers.
    property var launcherState: Search.defaultState()
    property string launcherRaw: ""

    readonly property bool smokeTest: Qt.application.arguments.indexOf("--smoke") !== -1
    Timer {
        interval: 1500
        running: app.smokeTest
        onTriggered: {
            console.log("SETTINGS_READY state=" + app.stateReady + " meta=" + app.metaLoaded
                + " launcher=" + app.launcherLoaded + " wallpapers=" + app.wallpapersCount)
            Qt.quit()
        }
    }

    readonly property string cliPath: '"$HOME/.local/bin/nabil-os"'
    readonly property string launcherConfigPath: '"${XDG_CONFIG_HOME:-$HOME/.config}/nabil-ember-launcherrc"'
    readonly property string launcherAppsPath: '"$HOME/.local/share/nabil-ember/settings/launcher_apps.py"'

    // ---------------------------------------------------------------------
    // One-shot command queue with token-protected responses
    // ---------------------------------------------------------------------
    property var commandQueue: []
    property var activeRequest: null
    property int requestCounter: 0
    property bool teardown: false

    function shellQuote(value) {
        return "'" + String(value === null || value === undefined ? "" : value).replace(/'/g, "'\\''") + "'"
    }

    function tokenFrom(sourceName) {
        const match = String(sourceName).match(/# nabil-settings-req=(\d+)/)
        return match ? parseInt(match[1], 10) : -1
    }

    function enqueue(kind, command, meta) {
        app.requestCounter += 1
        const request = {
            token: app.requestCounter,
            kind: kind,
            command: command,
            meta: meta || null
        }
        app.commandQueue.push(request)
        if (!app.activeRequest && !app.teardown)
            app.startNext()
        return request.token
    }

    function startNext() {
        if (app.activeRequest || app.teardown || app.commandQueue.length === 0)
            return
        const request = app.commandQueue.shift()
        request.source = request.command + " # nabil-settings-req=" + request.token + " # nabil-settings-kind=" + request.kind
        app.activeRequest = request
        runner.connectSource(request.source)
    }

    function finishRequest() {
        app.activeRequest = null
        if (!app.teardown)
            app.startNext()
    }

    Support.DataSource {
        id: runner
        engine: "executable"

        onNewData: (sourceName, data) => {
            runner.disconnectSource(sourceName)
            app.handleRunnerData(sourceName, data)
        }
    }

    // Kept separate from the DataSource signal so tests can feed a stale or
    // out-of-order response directly and verify it is ignored.
    function handleRunnerData(sourceName, data) {
        const payload = data || ({})
        const codeValue = payload["exit code"]
        const code = codeValue === undefined || codeValue === null ? 1 : Number(codeValue)
        const out = String(payload["stdout"] === undefined || payload["stdout"] === null ? "" : payload["stdout"])
        const err = String(payload["stderr"] === undefined || payload["stderr"] === null ? "" : payload["stderr"])
        const token = app.tokenFrom(sourceName)
        const request = app.activeRequest
        if (!request || token !== request.token) {
            // Stale/overlapping response: never touch current confirmed state.
            return
        }
        try {
            app.handleResponse(request, code, out, err)
        } catch (error) {
            console.warn("Ember Settings: response handling failed: " + error)
            app.endAction()
            app.notifyError("Unexpected error while processing a response.")
        }
        app.finishRequest()
    }

    Component.onCompleted: {
        app.refreshAll()
    }

    Component.onDestruction: {
        app.teardown = true
        app.commandQueue = []
        if (app.activeRequest) {
            runner.disconnectSource(app.activeRequest.source)
            app.activeRequest = null
        }
    }

    // ---------------------------------------------------------------------
    // Helpers
    // ---------------------------------------------------------------------
    function beginAction(kind, text) {
        app.actionBusy = true
        app.busyKind = kind
        app.operationText = text
        app.actionNotice = ""
        app.actionNoticeIsError = false
    }

    function endAction() {
        app.actionBusy = false
        app.busyKind = ""
        app.operationText = ""
    }

    function notifySuccess(message) {
        app.actionNotice = message
        app.actionNoticeIsError = false
    }

    function notifyError(message) {
        app.actionNotice = message
        app.actionNoticeIsError = true
    }

    function themeLabel(id) {
        switch (id) {
        case "ember": return "Ember"
        case "nordic": return "Nordic"
        case "minimal": return "Minimal"
        case "ice": return "Obsidian Ice"
        default: return id || "unknown"
        }
    }

    function performanceLabel(id) {
        return id === "low" ? "Low Resource" : (id === "balanced" ? "Balanced" : (id || "unknown"))
    }

    function navigate(id) {
        app.currentPage = Logic.normalizePage(id)
        if (settingsPanel)
            settingsPanel.navigate(app.currentPage)
    }

    function probeCommand() {
        return [
            'ver=""',
            '[ -f "$HOME/.local/share/nabil-ember/settings/VERSION" ] && ver=$(head -n 1 "$HOME/.local/share/nabil-ember/settings/VERSION" 2>/dev/null | tr -d "\\r")',
            'cli=0; [ -x "$HOME/.local/bin/nabil-os" ] && cli=1',
            'qml=0; if command -v qml6 >/dev/null 2>&1 || [ -x /usr/lib/qt6/bin/qml6 ] || [ -x /usr/lib64/qt6/bin/qml6 ] || [ -x /usr/lib/x86_64-linux-gnu/qt6/bin/qml6 ]; then qml=1; fi',
            'python=0; command -v python3 >/dev/null 2>&1 && python=1',
            'accent=0; [ -f "$HOME/.local/share/nabil-ember/settings/accent.py" ] && [ "$python" = "1" ] && command -v plasma-apply-colorscheme >/dev/null 2>&1 && accent=1',
            'launcher_apps=0; [ -f "$HOME/.local/share/nabil-ember/settings/launcher_apps.py" ] && [ "$python" = "1" ] && launcher_apps=1',
            'component_hud=0; [ -f "$HOME/.local/share/plasma/plasmoids/nabil.sweetneon.hud/metadata.json" ] && component_hud=1',
            'component_clock=0; [ -f "$HOME/.local/share/plasma/plasmoids/nabil.sweetneon.clock/metadata.json" ] && component_clock=1',
            'component_media=0; [ -f "$HOME/.local/share/plasma/plasmoids/nabil.crimson.media/metadata.json" ] && component_media=1',
            'component_controlcenter=0; [ -f "$HOME/.local/share/plasma/plasmoids/nabil.ember.controlcenter/metadata.json" ] && component_controlcenter=1',
            'component_launcher=0; [ -f "$HOME/.local/share/plasma/plasmoids/nabil.ember.launcher/metadata.json" ] && component_launcher=1',
            'state_file=0; [ -f "${XDG_STATE_HOME:-$HOME/.local/state}/nabil-ember/state.env" ] && state_file=1',
            'state_dir=0; [ -d "${XDG_STATE_HOME:-$HOME/.local/state}/nabil-ember" ] && state_dir=1',
            'launcher_config=0; [ -f "${XDG_CONFIG_HOME:-$HOME/.config}/nabil-ember-launcherrc" ] && launcher_config=1',
            'focus_tool=0; if command -v systemctl >/dev/null 2>&1 && command -v systemd-run >/dev/null 2>&1 && command -v kde-inhibit >/dev/null 2>&1; then focus_tool=1; fi',
            'kreadconfig=0; if command -v kreadconfig6 >/dev/null 2>&1 && command -v kwriteconfig6 >/dev/null 2>&1; then kreadconfig=1; fi',
            'systemsettings=0; command -v systemsettings >/dev/null 2>&1 && systemsettings=1',
            'settings_runner=0; for p in /usr/lib/*/qt6/plugins/kf6/krunner/krunner_systemsettings.so /usr/lib/qt6/plugins/kf6/krunner/krunner_systemsettings.so /usr/lib64/qt6/plugins/kf6/krunner/krunner_systemsettings.so; do if [ -f "$p" ]; then settings_runner=1; break; fi; done',
            'baloo_plugin=0; for p in /usr/share/krunner/dbusplugins/plasma-runner-baloosearch.desktop /usr/lib/*/qt6/plugins/kf6/krunner/krunner_baloosearch.so /usr/lib/qt6/plugins/kf6/krunner/krunner_baloosearch.so /usr/lib64/qt6/plugins/kf6/krunner/krunner_baloosearch.so; do if [ -f "$p" ]; then baloo_plugin=1; break; fi; done',
            'baloo_service=0; for p in /usr/share/dbus-1/services/org.kde.runners.baloo.service /usr/lib/*/libexec/baloorunner /usr/libexec/baloorunner /usr/lib/*/qt6/plugins/kf6/krunner/krunner_baloosearch.so; do if [ -f "$p" ]; then baloo_service=1; break; fi; done',
            'baloo_status=missing; if command -v balooctl6 >/dev/null 2>&1; then if timeout 2 balooctl6 status >/dev/null 2>&1; then baloo_status=ok; else baloo_status=disabled; fi; fi',
            'printf "settings_probe=1\\nversion=%s\\ncli=%s\\nqml=%s\\npython=%s\\naccent=%s\\nlauncher_apps=%s\\ncomponent_hud=%s\\ncomponent_clock=%s\\ncomponent_media=%s\\ncomponent_controlcenter=%s\\ncomponent_launcher=%s\\nstate_file=%s\\nstate_dir=%s\\nlauncher_config=%s\\nfocus_tool=%s\\nkreadconfig=%s\\nsystemsettings=%s\\nsettings_runner=%s\\nbaloo_plugin=%s\\nbaloo_service=%s\\nbaloo_status=%s\\n" "$ver" "$cli" "$qml" "$python" "$accent" "$launcher_apps" "$component_hud" "$component_clock" "$component_media" "$component_controlcenter" "$component_launcher" "$state_file" "$state_dir" "$launcher_config" "$focus_tool" "$kreadconfig" "$systemsettings" "$settings_runner" "$baloo_plugin" "$baloo_service" "$baloo_status"'
        ].join("\n")
    }

    function launcherReadCommand() {
        const script = 'cur=""; if command -v kreadconfig6 >/dev/null 2>&1; then cur=$(kreadconfig6 --file "$1" --group Launcher --key state 2>/dev/null || true); elif [ -f "$1" ]; then if grep -q "^state=" "$1"; then cur=$(sed -n "s/^state=//p" "$1" | head -n 1); else cur=$(cat "$1"); fi; fi; printf "%s" "$cur"'
        return 'cfg=' + app.launcherConfigPath + '; lock="${cfg}.nabil.lock"; mkdir -p "${cfg%/*}"; '
            + 'if command -v flock >/dev/null 2>&1; then flock -w 3 "$lock" sh -c ' + app.shellQuote(script) + ' sh "$cfg"; '
            + 'else sh -c ' + app.shellQuote(script) + ' sh "$cfg"; fi'
    }

    function launcherWriteCommand(expectedRaw, payload) {
        const script = 'cfg="$1"; expected="$2"; payload="$3"; cur=""; if command -v kreadconfig6 >/dev/null 2>&1; then cur=$(kreadconfig6 --file "$cfg" --group Launcher --key state 2>/dev/null || true); elif [ -f "$cfg" ]; then if grep -q "^state=" "$cfg"; then cur=$(sed -n "s/^state=//p" "$cfg" | head -n 1); else cur=$(cat "$cfg"); fi; fi; if [ "$cur" != "$expected" ]; then printf "NABIL_LAUNCHER_CONFLICT\\n%s" "$cur"; exit 3; fi; if command -v kwriteconfig6 >/dev/null 2>&1; then kwriteconfig6 --file "$cfg" --group Launcher --key state --type string "$payload" || exit 1; else mkdir -p "${cfg%/*}" && tmp="$cfg.tmp.$$" && printf "%s\\n" "$payload" > "$tmp" && mv "$tmp" "$cfg" || exit 1; fi; printf "NABIL_LAUNCHER_SAVED"'
        return 'cfg=' + app.launcherConfigPath + '; lock="${cfg}.nabil.lock"; mkdir -p "${cfg%/*}"; '
            + 'if command -v flock >/dev/null 2>&1; then flock -w 3 "$lock" sh -c ' + app.shellQuote(script) + ' sh "$cfg" '
            + app.shellQuote(expectedRaw) + ' ' + app.shellQuote(payload) + '; '
            + 'else sh -c ' + app.shellQuote(script) + ' sh "$cfg" '
            + app.shellQuote(expectedRaw) + ' ' + app.shellQuote(payload) + '; fi'
    }

    // ---------------------------------------------------------------------
    // Read / refresh requests
    // ---------------------------------------------------------------------
    function refreshAll() {
        app.metaLoading = true
        app.metaError = ""
        app.stateLoading = true
        app.wallpapersLoading = true
        app.launcherLoading = true
        app.launcherAppsLoading = true
        app.snapshotsLoading = true
        app.enqueue("probe", app.probeCommand(), { initial: true })
    }

    function refreshMeta() {
        app.metaLoading = true
        app.metaError = ""
        app.enqueue("probe", app.probeCommand(), { initial: false })
    }

    function requestState(meta) {
        app.stateLoading = !app.stateReady
        app.enqueue("ui-state", app.cliPath + " ui-state", meta || null)
    }

    function requestWallpapers() {
        app.wallpapersLoading = true
        app.wallpapersError = ""
        if (!app.cliAvailable) {
            app.wallpapersLoading = false
            app.wallpapersError = "nabil-os CLI is unavailable, so wallpapers cannot be listed."
            app.wallpapersCount = -1
            return
        }
        app.enqueue("wallpapers", app.cliPath + " wallpaper list", null)
    }

    function requestSnapshots() {
        app.snapshotsLoading = true
        app.snapshotsError = ""
        if (!app.cliAvailable) {
            app.snapshotsLoading = false
            app.snapshotsError = "nabil-os CLI is unavailable, so backups cannot be listed."
            app.snapshots = []
            app.snapshotsEmpty = false
            app.snapshotsCount = -1
            return
        }
        app.enqueue("snapshots", app.cliPath + " list", null)
    }

    function requestLauncherApps() {
        app.launcherAppsLoading = true
        app.launcherAppsError = ""
        if (!app.capabilities || !app.capabilities.python || !app.capabilities.launcherApps) {
            app.launcherAppsLoading = false
            app.launcherAppsLoaded = false
            app.launcherApps = []
            app.launcherAppsError = "The installed applications catalog needs python3 and the deployed launcher_apps.py helper."
            return
        }
        app.enqueue("apps", 'python3 ' + app.launcherAppsPath, null)
    }

    function requestLauncher(meta) {
        app.launcherLoading = !app.launcherLoaded
        app.launcherError = ""
        app.enqueue("launcher-read", app.launcherReadCommand(), meta || null)
    }

    function refreshLauncher() {
        app.metaLoading = true
        app.metaError = ""
        app.enqueue("probe", app.probeCommand(), { initial: false, afterProbe: "launcher" })
    }

    // ---------------------------------------------------------------------
    // Response dispatch
    // ---------------------------------------------------------------------
    function handleResponse(request, code, out, err) {
        switch (request.kind) {
        case "probe": app.handleProbe(code, out, err, request.meta); break
        case "ui-state": app.handleUiState(code, out, err, request.meta); break
        case "wallpapers": app.handleWallpapers(code, out, err); break
        case "snapshots": app.handleSnapshots(code, out, err); break
        case "apps": app.handleApps(code, out, err); break
        case "launcher-read": app.handleLauncherRead(code, out, err, request.meta); break
        case "launcher-write": app.handleLauncherWrite(code, out, err, request.meta); break
        case "theme": app.handleTheme(code, out, err, request.meta); break
        case "perf": app.handlePerf(code, out, err, request.meta); break
        case "focus": app.handleFocus(code, out, err, request.meta); break
        case "gaming": app.handleGaming(code, out, err, request.meta); break
        case "accent": app.handleAccent(code, out, err, request.meta); break
        case "wallpaper": app.handleWallpaper(code, out, err, request.meta); break
        case "backup": app.handleBackup(code, out, err); break
        case "restore": app.handleRestore(code, out, err); break
        default:
            console.warn("Ember Settings: unknown request kind " + request.kind)
        }
    }

    function handleProbe(code, out, err, meta) {
        const parsed = Logic.parseProbe(out, code, err)
        app.metaLoading = false
        if (!parsed.ok) {
            app.metaError = parsed.error
            app.metaLoaded = false
            app.cliAvailable = false
            app.accentAvailable = false
            app.focusToolAvailable = false
            app.capabilities = {}
            app.components = {}
            app.configStatus = ({})
            app.providers = []
        } else {
            const info = parsed.meta
            if (info.version !== "")
                app.emberVersion = info.version
            else
                app.emberVersion = ""
            app.metaError = ""
            app.metaLoaded = true
            app.capabilities = info.capabilities
            app.components = info.components
            app.configStatus = info.config
            app.providers = info.providers
            app.cliAvailable = info.capabilities.cli
            app.accentAvailable = info.capabilities.accent
            app.focusToolAvailable = info.capabilities.focusTool
        }

        if (meta && meta.afterProbe === "launcher") {
            app.requestLauncher()
            app.requestLauncherApps()
            return
        }

        // The initial read sequence runs after the capability probe so missing
        // CLI/helper capabilities are reported explicitly without spawning
        // commands that cannot work.
        if (meta && meta.initial) {
            if (app.cliAvailable) {
                app.requestState()
                app.requestWallpapers()
                app.requestSnapshots()
            } else {
                const unavailable = parsed.ok
                    ? "nabil-os CLI is unavailable at ~/.local/bin/nabil-os."
                    : (parsed.error || "Could not inspect Ember capabilities.")
                app.stateLoading = false
                app.stateReady = false
                app.stateError = unavailable
                app.wallpapersLoading = false
                app.wallpapersError = unavailable
                app.wallpapersCount = -1
                app.snapshotsLoading = false
                app.snapshotsError = unavailable
                app.snapshotsCount = -1
                app.snapshots = []
            }
            app.requestLauncher()
            app.requestLauncherApps()
        }
    }

    function applyConfirmedState(state, meta) {
        const previousTheme = app.activeTheme
        const previousPerformance = app.activePerformance

        const themeSync = Logic.syncSelection({
            applied: previousTheme,
            pending: app.pendingTheme,
            failed: app.failedTheme
        }, state.theme, Logic.isValidTheme)
        const perfSync = Logic.syncSelection({
            applied: previousPerformance,
            pending: app.pendingPerformance,
            failed: app.failedPerformance
        }, state.performance, Logic.isValidPerformance)

        app.pendingTheme = themeSync.pending
        app.failedTheme = themeSync.failed
        app.pendingPerformance = perfSync.pending
        app.failedPerformance = perfSync.failed

        app.activeTheme = state.theme
        app.activePerformance = state.performance
        app.focusMode = state.focusMode
        app.gamingMode = state.gamingMode
        app.automaticAccent = state.automaticAccent
        app.wallpaperUrl = state.wallpaperUrl
        app.wallpaperName = state.wallpaperUrl !== "" ? Logic.basenameFromFileUrl(state.wallpaperUrl) : ""

        EmberTokens.themeOverride = state.theme
        EmberTokens.resourceMode = state.performance === "low" ? "low" : ""
        app.stateReady = true
        app.stateLoading = false
        app.stateError = ""
    }

    function failConfirmation(meta, message) {
        if (!meta || !meta.purpose)
            return false
        switch (meta.purpose) {
        case "theme":
            app.pendingTheme = ""
            app.failedTheme = meta.requested
            app.notifyError(message)
            app.endAction()
            app.requestState(null)
            return true
        case "performance":
            app.pendingPerformance = ""
            app.failedPerformance = meta.requested
            app.notifyError(message)
            app.endAction()
            app.requestState(null)
            return true
        case "focus":
            app.focusPending = false
            app.focusFailed = true
            app.notifyError(message)
            app.endAction()
            app.requestState(null)
            return true
        case "gaming":
            app.gamingPending = false
            app.gamingFailed = true
            app.notifyError(message)
            app.endAction()
            app.requestState(null)
            return true
        case "accent":
        case "accent-reset":
        case "wallpaper":
        case "appearance-reset":
            app.notifyError(message)
            app.endAction()
            app.requestState(null)
            return true
        default:
            return false
        }
    }

    function handleUiState(code, out, err, meta) {
        const parsed = Logic.parseUiState(out, code, err)
        if (!parsed.ok) {
            app.stateLoading = false
            if (!app.stateReady) {
                app.stateError = parsed.error
                app.stateActiveUnavailable()
            }
            const handled = app.failConfirmation(meta, parsed.error)
            if (!handled && app.stateReady && (!meta || !meta.purpose)) {
                // Never let a failed refresh pass silently while showing stale state.
                app.notifyError("Could not refresh confirmed state: " + parsed.error)
            }
            return
        }

        const state = parsed.state
        app.applyConfirmedState(state, meta)

        if (!meta || !meta.purpose)
            return

        switch (meta.purpose) {
        case "theme":
            app.pendingTheme = ""
            if (state.theme === meta.requested) {
                app.failedTheme = ""
                app.notifySuccess("Theme switched to " + app.themeLabel(state.theme) + ".")
            } else {
                app.failedTheme = meta.requested
                app.notifyError("Could not confirm theme " + app.themeLabel(meta.requested)
                    + ". Active theme remains " + app.themeLabel(state.theme) + ".")
            }
            app.endAction()
            break
        case "performance":
            app.pendingPerformance = ""
            if (state.performance === meta.requested) {
                app.failedPerformance = ""
                app.notifySuccess("Performance profile set to " + app.performanceLabel(state.performance) + ".")
            } else {
                app.failedPerformance = meta.requested
                app.notifyError("Could not confirm performance profile "
                    + app.performanceLabel(meta.requested) + ". Active profile remains "
                    + app.performanceLabel(state.performance) + ".")
            }
            app.endAction()
            break
        case "focus":
            app.focusPending = false
            app.focusFailed = state.focusMode !== meta.requested
            if (app.focusFailed)
                app.notifyError("Focus Mode could not be confirmed. Showing the last confirmed state.")
            else
                app.notifySuccess("Focus Mode " + (state.focusMode ? "enabled" : "disabled") + ".")
            app.endAction()
            break
        case "gaming":
            app.gamingPending = false
            app.gamingFailed = state.gamingMode !== meta.requested
            if (app.gamingFailed)
                app.notifyError("Gaming Mode could not be confirmed. Showing the last confirmed state.")
            else
                app.notifySuccess("Gaming Mode " + (state.gamingMode ? "enabled" : "disabled") + ".")
            app.endAction()
            break
        case "accent":
            if (state.automaticAccent !== meta.requested) {
                app.notifyError("Wallpaper accent change could not be confirmed. Showing the last confirmed state.")
            } else {
                app.notifySuccess(meta.requested
                    ? "Accent now follows the wallpaper."
                    : "Accent returned to the theme default.")
            }
            app.endAction()
            break
        case "accent-reset":
            if (!state.automaticAccent) {
                app.notifyError("Wallpaper accent reset could not be confirmed. Showing the last confirmed state.")
            } else {
                app.notifySuccess("Saved wallpaper accent override cleared and resampled.")
            }
            app.endAction()
            break
        case "wallpaper":
            app.notifySuccess(app.wallpaperName !== ""
                ? "Wallpaper switched to " + app.wallpaperName + "."
                : "Wallpaper switched.")
            app.enqueue("wallpapers", app.cliPath + " wallpaper list", null)
            app.wallpapersLoading = true
            app.endAction()
            break
        case "appearance-reset":
            if (state.theme !== "ember" || state.automaticAccent) {
                app.notifyError("Appearance defaults could not be confirmed. Showing the last confirmed state.")
            } else {
                app.failedTheme = ""
                app.pendingTheme = ""
                app.notifySuccess("Ember theme and theme-default accent restored. Wallpapers were not modified.")
            }
            app.endAction()
            break
        }
    }

    function stateActiveUnavailable() {
        app.activeTheme = ""
        app.activePerformance = ""
        app.focusMode = false
        app.gamingMode = false
        app.automaticAccent = false
        app.wallpaperUrl = ""
        app.wallpaperName = ""
    }

    function handleWallpapers(code, out, err) {
        const parsed = Logic.parseWallpapers(out, code, err)
        app.wallpapersLoading = false
        if (!parsed.ok) {
            app.wallpapersError = parsed.error
            app.wallpapers = []
            app.wallpapersEmpty = false
            app.wallpapersCount = -1
            return
        }
        app.wallpapersError = ""
        app.wallpapers = parsed.wallpapers
        app.wallpapersEmpty = parsed.empty
        app.wallpapersCount = parsed.wallpapers.length
    }

    function handleSnapshots(code, out, err) {
        const parsed = Logic.parseSnapshots(out, code, err)
        app.snapshotsLoading = false
        if (!parsed.ok) {
            app.snapshotsError = parsed.error
            app.snapshots = []
            app.snapshotsEmpty = false
            app.snapshotsCount = -1
            return
        }
        app.snapshotsError = ""
        app.snapshots = parsed.snapshots
        app.snapshotsEmpty = parsed.empty
        app.snapshotsCount = parsed.snapshots.length
    }

    function handleApps(code, out, err) {
        const parsed = Logic.parseAppCatalog(out, code, err)
        app.launcherAppsLoading = false
        if (!parsed.ok) {
            app.launcherAppsError = parsed.error
            app.launcherApps = []
            app.launcherAppsLoaded = false
            return
        }
        app.launcherAppsError = ""
        app.launcherApps = parsed.apps
        app.launcherAppsLoaded = true
    }

    // ---------------------------------------------------------------------
    // Launcher preferences (shared format + shared lock with Launcher)
    // ---------------------------------------------------------------------
    function parseLauncherConfig(raw) {
        const text = String(raw === null || raw === undefined ? "" : raw)
        if (text.trim() === "") {
            return { ok: true, error: "", raw: "", state: Search.defaultState() }
        }
        let parsed
        try {
            parsed = JSON.parse(text)
        } catch (error) {
            return {
                ok: false,
                error: "Launcher configuration in ~/.config/nabil-ember-launcherrc is not valid JSON.",
                raw: text,
                state: Search.defaultState()
            }
        }
        if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
            return {
                ok: false,
                error: "Launcher configuration in ~/.config/nabil-ember-launcherrc has an unexpected shape.",
                raw: text,
                state: Search.defaultState()
            }
        }
        return { ok: true, error: "", raw: text.trim(), state: Search.sanitizeState(parsed) }
    }

    function applyLauncherState(state) {
        app.launcherState = state
        app.launcherPinned = state.pinned.slice()
        app.launcherHistory = state.history.slice()
        app.launcherHistoryEnabled = state.historyEnabled
        app.launcherHistoryCount = state.history.length
    }

    function handleLauncherRead(code, out, err, meta) {
        app.launcherLoading = false
        if (code !== 0) {
            app.launcherError = Logic.errorText(out, err, "Could not read launcher preferences.")
            app.launcherLoaded = false
            if (app.busyKind === "launcher") {
                app.notifyError("Could not verify launcher preferences: " + app.launcherError)
                app.endAction()
            }
            return
        }
        const parsed = app.parseLauncherConfig(out)
        if (!parsed.ok) {
            app.launcherError = parsed.error
            app.launcherLoaded = false
            app.launcherRaw = ""
            if (app.busyKind === "launcher") {
                app.notifyError(parsed.error)
                app.endAction()
            }
            return
        }
        app.launcherError = ""
        app.launcherRaw = parsed.raw
        app.launcherLoaded = true
        app.applyLauncherState(parsed.state)

        if (meta && meta.verifyOp) {
            const expected = meta.expectedPayload
            const actual = Search.serializeState(parsed.state)
            if (expected !== undefined && expected !== null && actual !== expected) {
                app.notifyError("Launcher preference could not be verified after writing.")
            } else {
                const op = meta.verifyOp
                if (op.type === "history")
                    app.notifySuccess(op.enabled ? "Launch history enabled." : "Launch history disabled.")
                else if (op.type === "clear")
                    app.notifySuccess("Launch history cleared. Pinned items were kept.")
                else if (op.type === "pin")
                    app.notifySuccess((op.pinned ? "Pinned " : "Unpinned ") + op.id + ".")
            }
            app.endAction()
            return
        }

        if (meta && meta.retryOp) {
            app.performLauncherOperation(meta.retryOp, meta.retry || 0)
        }
    }

    function handleLauncherWrite(code, out, err, meta) {
        if (code === 0) {
            app.operationText = "Verifying launcher preferences…"
            app.enqueue("launcher-read", app.launcherReadCommand(), {
                verifyOp: meta.op,
                expectedPayload: meta.payload
            })
            return
        }
        if (code === 3 && String(out).indexOf("NABIL_LAUNCHER_CONFLICT") !== -1) {
            const lines = String(out).split("\n")
            lines.shift()
            const currentRaw = lines.join("\n")
            const parsed = app.parseLauncherConfig(currentRaw)
            if (parsed.ok) {
                app.launcherRaw = parsed.raw
                app.applyLauncherState(parsed.state)
                const retry = (meta.retry || 0)
                if (retry < 2) {
                    app.operationText = "Launcher changed elsewhere; merging and retrying…"
                    app.performLauncherOperation(meta.op, retry + 1)
                    return
                }
            }
            app.notifyError("Launcher preferences changed concurrently and could not be saved safely.")
            app.endAction()
            app.enqueue("launcher-read", app.launcherReadCommand(), null)
            return
        }
        app.notifyError("Launcher preference was not saved: "
            + Logic.errorText(out, err, "kwriteconfig6 failed."))
        app.endAction()
        app.enqueue("launcher-read", app.launcherReadCommand(), null)
    }

    function performLauncherOperation(op, retryCount) {
        let next
        if (op.type === "history")
            next = Search.setHistoryEnabled(app.launcherState, op.enabled)
        else if (op.type === "clear")
            next = Search.clearHistory(app.launcherState)
        else if (op.type === "pin")
            next = Search.setPinned(app.launcherState, op.id, op.pinned)
        else {
            app.notifyError("Unsupported launcher preference operation.")
            app.endAction()
            return
        }
        const payload = Search.serializeState(next)
        if (payload === Search.serializeState(app.launcherState) && op.type !== "clear") {
            app.endAction()
            return
        }
        app.enqueue("launcher-write", app.launcherWriteCommand(app.launcherRaw, payload), {
            op: op,
            payload: payload,
            retry: retryCount || 0
        })
    }

    // ---------------------------------------------------------------------
    // Mutation response handlers
    // ---------------------------------------------------------------------
    function handleTheme(code, out, err, meta) {
        if (code !== 0) {
            if (meta && meta.resetAppearance) {
                app.notifyError("Could not restore appearance defaults: "
                    + Logic.errorText(out, err, "nabil-os theme failed."))
                app.endAction()
            } else {
                const requested = meta && meta.requested ? meta.requested : app.pendingTheme
                app.pendingTheme = ""
                app.failedTheme = requested
                app.notifyError("Could not apply theme: " + Logic.errorText(out, err, "nabil-os theme failed."))
                app.endAction()
            }
            app.requestState(null)
            return
        }
        if (meta && meta.resetAppearance) {
            app.operationText = "Resetting wallpaper accent…"
            app.enqueue("accent", app.cliPath + " accent off", { resetAppearance: true })
            return
        }
        app.operationText = "Confirming theme change…"
        app.requestState({ purpose: "theme", requested: meta.requested })
    }

    function handlePerf(code, out, err, meta) {
        if (code !== 0) {
            app.pendingPerformance = ""
            app.failedPerformance = meta.requested
            app.notifyError("Could not apply performance profile: "
                + Logic.errorText(out, err, "nabil-os perf failed."))
            app.endAction()
            app.requestState(null)
            return
        }
        app.operationText = "Confirming performance profile…"
        app.requestState({ purpose: "performance", requested: meta.requested })
    }

    function handleFocus(code, out, err, meta) {
        if (code !== 0) {
            app.focusPending = false
            app.focusFailed = true
            app.notifyError("Could not update Focus Mode: " + Logic.errorText(out, err, "nabil-os focus failed."))
            app.endAction()
            app.requestState(null)
            return
        }
        app.operationText = "Confirming Focus Mode…"
        app.requestState({ purpose: "focus", requested: meta.requested })
    }

    function handleGaming(code, out, err, meta) {
        if (code !== 0) {
            app.gamingPending = false
            app.gamingFailed = true
            app.notifyError("Could not update Gaming Mode: " + Logic.errorText(out, err, "nabil-os gaming failed."))
            app.endAction()
            app.requestState(null)
            return
        }
        app.operationText = "Confirming Gaming Mode…"
        app.requestState({ purpose: "gaming", requested: meta.requested })
    }

    function handleAccent(code, out, err, meta) {
        if (code !== 0) {
            const prefix = meta && meta.resetAppearance
                ? "Could not restore appearance defaults: "
                : (meta && meta.resetOverride
                    ? "Could not reset wallpaper accent override: "
                    : "Could not change wallpaper accent: ")
            app.notifyError(prefix + Logic.errorText(out, err, "nabil-os accent failed."))
            app.endAction()
            app.requestState(null)
            return
        }
        app.operationText = meta && meta.resetAppearance
            ? "Confirming restored appearance…"
            : "Confirming wallpaper accent…"
        if (meta && meta.resetAppearance)
            app.requestState({ purpose: "appearance-reset" })
        else if (meta && meta.resetOverride)
            app.requestState({ purpose: "accent-reset" })
        else
            app.requestState({ purpose: "accent", requested: meta.expected })
    }

    function handleWallpaper(code, out, err) {
        if (code !== 0) {
            app.notifyError("Could not switch wallpaper: "
                + Logic.errorText(out, err, "nabil-os wallpaper failed."))
            app.endAction()
            app.requestState(null)
            return
        }
        app.operationText = "Confirming wallpaper change…"
        app.requestState({ purpose: "wallpaper" })
    }

    function handleBackup(code, out, err) {
        const parsed = Logic.parseBackupResult(out, err, code)
        if (!parsed.ok) {
            app.notifyError("Could not create backup: " + parsed.error)
            app.endAction()
            return
        }
        app.notifySuccess("Backup saved to " + parsed.path)
        app.endAction()
        app.requestSnapshots()
    }

    function handleRestore(code, out, err) {
        const parsed = Logic.parseRestoreResult(out, err, code)
        if (!parsed.ok) {
            app.notifyError("Could not restore snapshot: " + parsed.error)
            app.endAction()
            app.requestState(null)
            app.requestWallpapers()
            app.requestSnapshots()
            return
        }
        app.notifySuccess("Snapshot restored. Log out and back in to reload desktop settings.")
        app.endAction()
        app.requestState(null)
        app.requestWallpapers()
        app.requestSnapshots()
    }

    // ---------------------------------------------------------------------
    // UI action entry points
    // ---------------------------------------------------------------------
    function requestThemePreview(id) {
        if (!app.stateReady || app.actionBusy || !Logic.isValidTheme(id))
            return
        app.pendingTheme = id === app.activeTheme ? "" : id
        app.failedTheme = ""
        app.actionNotice = ""
    }

    function applyPendingTheme() {
        if (app.actionBusy || !app.stateReady || !app.cliAvailable || !Logic.isValidTheme(app.pendingTheme))
            return
        const requested = app.pendingTheme
        app.beginAction("theme", "Applying " + app.themeLabel(requested) + " theme…")
        app.enqueue("theme", app.cliPath + " theme " + app.shellQuote(requested), { requested: requested })
    }

    function cancelPendingTheme() {
        if (app.actionBusy) return
        const next = Logic.cancelSelection({ applied: app.activeTheme, pending: app.pendingTheme, failed: app.failedTheme })
        app.pendingTheme = next.pending
        app.failedTheme = next.failed
    }

    function requestPerformancePreview(id) {
        if (!app.stateReady || app.actionBusy || !Logic.isValidPerformance(id))
            return
        app.pendingPerformance = id === app.activePerformance ? "" : id
        app.failedPerformance = ""
        app.actionNotice = ""
    }

    function applyPendingPerformance() {
        if (app.actionBusy || !app.stateReady || !app.cliAvailable
            || !Logic.isValidPerformance(app.pendingPerformance))
            return
        const requested = app.pendingPerformance
        app.beginAction("perf", "Applying " + app.performanceLabel(requested) + " profile…")
        app.enqueue("perf", app.cliPath + " perf " + app.shellQuote(requested), { requested: requested })
    }

    function cancelPendingPerformance() {
        if (app.actionBusy) return
        const next = Logic.cancelSelection({
            applied: app.activePerformance,
            pending: app.pendingPerformance,
            failed: app.failedPerformance
        })
        app.pendingPerformance = next.pending
        app.failedPerformance = next.failed
    }

    function requestAppearanceReset() {
        if (app.actionBusy || !app.stateReady || !app.cliAvailable || !app.accentAvailable)
            return
        app.beginAction("appearance-reset", "Restoring Ember theme and default accent…")
        app.enqueue("theme", app.cliPath + " theme ember", { resetAppearance: true })
    }

    function requestWallpaperNext() {
        if (app.actionBusy || !app.stateReady || !app.cliAvailable || app.wallpapers.length === 0)
            return
        app.beginAction("wallpaper", "Switching to the next wallpaper…")
        app.enqueue("wallpaper", app.cliPath + " wallpaper next", null)
    }

    function requestWallpaperSelected(index) {
        const value = Number(index)
        if (app.actionBusy || !app.stateReady || !app.cliAvailable || !isFinite(value) || value < 1)
            return
        let exists = false
        for (let i = 0; i < app.wallpapers.length; ++i) {
            if (app.wallpapers[i] && app.wallpapers[i].index === value) {
                exists = true
                break
            }
        }
        if (!exists)
            return
        app.beginAction("wallpaper", "Applying selected wallpaper…")
        app.enqueue("wallpaper", app.cliPath + " wallpaper " + Math.floor(value), null)
    }

    function requestAccentToggle(enabled) {
        if (app.actionBusy || !app.stateReady || !app.cliAvailable || !app.accentAvailable)
            return
        app.beginAction("accent", enabled ? "Matching accent to wallpaper…" : "Restoring theme-default accent…")
        app.enqueue("accent", app.cliPath + " accent " + (enabled ? "auto" : "off"), { expected: !!enabled })
    }

    function requestAccentReset() {
        if (app.actionBusy || !app.stateReady || !app.cliAvailable || !app.accentAvailable
            || app.wallpaperUrl === "")
            return
        app.beginAction("accent", "Resetting saved accent override…")
        app.enqueue("accent", app.cliPath + " accent reset", { expected: true, resetOverride: true })
    }

    function requestFocus(enabled) {
        if (app.actionBusy || !app.stateReady || !app.cliAvailable || !app.focusToolAvailable)
            return
        app.focusPending = true
        app.focusFailed = false
        app.beginAction("focus", enabled ? "Enabling Focus Mode…" : "Disabling Focus Mode…")
        app.enqueue("focus", app.cliPath + " focus " + (enabled ? "on" : "off"), { requested: !!enabled })
    }

    function requestGaming(enabled) {
        if (app.actionBusy || !app.stateReady || !app.cliAvailable)
            return
        app.gamingPending = true
        app.gamingFailed = false
        app.beginAction("gaming", enabled ? "Enabling Gaming Mode…" : "Disabling Gaming Mode…")
        app.enqueue("gaming", app.cliPath + " gaming " + (enabled ? "on" : "off"), { requested: !!enabled })
    }

    function isAllowedPinId(id) {
        if (!Search.isPinnableId(id)) return false
        if (String(id).indexOf("action:") === 0)
            return Logic.launcherActionTitle(id) !== ""
        return String(id).indexOf("app:") === 0 && String(id).length > 4
    }

    function requestLauncherHistory(enabled) {
        if (app.actionBusy || !app.launcherLoaded) return
        app.beginAction("launcher", enabled ? "Enabling launch history…" : "Disabling launch history…")
        app.performLauncherOperation({ type: "history", enabled: !!enabled }, 0)
    }

    function requestLauncherClearHistory() {
        if (app.actionBusy || !app.launcherLoaded || app.launcherHistory.length === 0) return
        app.beginAction("launcher", "Clearing launch history…")
        app.performLauncherOperation({ type: "clear" }, 0)
    }

    function requestLauncherPin(id, pinned) {
        if (app.actionBusy || !app.launcherLoaded || !app.isAllowedPinId(id)) return
        if (pinned && app.launcherPinned.length >= Search.MAX_PINNED
            && app.launcherPinned.indexOf(id) === -1)
            return
        app.beginAction("launcher", (pinned ? "Pinning " : "Unpinning ") + id + "…")
        app.performLauncherOperation({ type: "pin", id: id, pinned: !!pinned }, 0)
    }

    function requestBackup(name) {
        if (app.actionBusy || !app.cliAvailable) return
        const checked = Logic.validateBackupName(name)
        if (!checked.ok) {
            app.notifyError(checked.error)
            return
        }
        app.beginAction("backup", checked.name === ""
            ? "Creating timestamped backup…"
            : "Creating backup " + checked.name + "…")
        app.enqueue("backup", app.cliPath + " backup"
            + (checked.name === "" ? "" : " " + app.shellQuote(checked.name)), null)
    }

    function requestRestore(snapshot, confirmed) {
        if (app.actionBusy) return
        const check = Logic.validateRestoreRequest(snapshot, app.snapshots, confirmed, app.actionBusy)
        if (!check.ok) {
            app.notifyError(check.error)
            return
        }
        app.beginAction("restore", "Restoring snapshot " + snapshot + "…")
        app.enqueue("restore", app.cliPath + " restore " + app.shellQuote(snapshot), null)
    }

    function reloadLauncher() {
        if (app.actionBusy) return
        app.refreshLauncher()
    }

    function reloadSnapshots() {
        if (app.actionBusy) return
        app.requestSnapshots()
    }

    function reloadWallpapers() {
        if (app.actionBusy) return
        app.requestWallpapers()
    }

    // ---------------------------------------------------------------------
    // Presentation
    // ---------------------------------------------------------------------
    SettingsPanel {
        id: settingsPanel
        anchors.fill: parent
        requestedPage: app.currentPage
        emberVersion: app.emberVersion
        metaLoading: app.metaLoading
        metaLoaded: app.metaLoaded
        metaError: app.metaError
        capabilities: app.capabilities
        components: app.components
        configStatus: app.configStatus
        providers: app.providers
        cliAvailable: app.cliAvailable
        accentAvailable: app.accentAvailable
        focusToolAvailable: app.focusToolAvailable
        stateLoading: app.stateLoading
        stateReady: app.stateReady
        stateError: app.stateError
        activeTheme: app.activeTheme
        activePerformance: app.activePerformance
        wallpaperUrl: app.wallpaperUrl
        wallpaperName: app.wallpaperName
        focusMode: app.focusMode
        gamingMode: app.gamingMode
        automaticAccent: app.automaticAccent
        pendingTheme: app.pendingTheme
        failedTheme: app.failedTheme
        pendingPerformance: app.pendingPerformance
        failedPerformance: app.failedPerformance
        focusPending: app.focusPending
        gamingPending: app.gamingPending
        focusFailed: app.focusFailed
        gamingFailed: app.gamingFailed
        actionBusy: app.actionBusy
        busyKind: app.busyKind
        operationText: app.operationText
        actionNotice: app.actionNotice
        actionNoticeIsError: app.actionNoticeIsError
        wallpapers: app.wallpapers
        wallpapersLoading: app.wallpapersLoading
        wallpapersEmpty: app.wallpapersEmpty
        wallpapersError: app.wallpapersError
        wallpapersCount: app.wallpapersCount
        launcherLoaded: app.launcherLoaded
        launcherLoading: app.launcherLoading
        launcherError: app.launcherError
        launcherHistoryEnabled: app.launcherHistoryEnabled
        launcherPinned: app.launcherPinned
        launcherHistory: app.launcherHistory
        launcherHistoryCount: app.launcherHistoryCount
        launcherApps: app.launcherApps
        launcherAppsLoading: app.launcherAppsLoading
        launcherAppsLoaded: app.launcherAppsLoaded
        launcherAppsError: app.launcherAppsError
        snapshots: app.snapshots
        snapshotsLoading: app.snapshotsLoading
        snapshotsEmpty: app.snapshotsEmpty
        snapshotsError: app.snapshotsError
        snapshotsCount: app.snapshotsCount

        onPageChanged: (id) => app.currentPage = id
        onNoticeDismissed: {
            app.actionNotice = ""
            app.actionNoticeIsError = false
        }
        onStateRetryRequested: app.requestState({ retryOnFailure: true })
        onMetaRetryRequested: app.refreshMeta()
        onDesktopReloadRequested: app.requestState({ retryOnFailure: true })
        onAboutReloadRequested: app.refreshMeta()
        onLauncherReloadRequested: app.reloadLauncher()

        onThemePreviewRequested: (id) => app.requestThemePreview(id)
        onAppearanceApplyRequested: app.applyPendingTheme()
        onAppearanceCancelRequested: app.cancelPendingTheme()
        onWallpaperNextRequested: app.requestWallpaperNext()
        onWallpaperReloadRequested: app.reloadWallpapers()
        onWallpaperSelected: (index) => app.requestWallpaperSelected(index)
        onAccentToggleRequested: (enabled) => app.requestAccentToggle(enabled)
        onAccentResetRequested: app.requestAccentReset()
        onAppearanceResetRequested: app.requestAppearanceReset()

        onFocusRequested: (enabled) => app.requestFocus(enabled)
        onGamingRequested: (enabled) => app.requestGaming(enabled)

        onLauncherHistoryEnabledRequested: (enabled) => app.requestLauncherHistory(enabled)
        onLauncherClearHistoryRequested: app.requestLauncherClearHistory()
        onLauncherPinRequested: (id, pinned) => app.requestLauncherPin(id, pinned)

        onPerformancePreviewRequested: (id) => app.requestPerformancePreview(id)
        onPerformanceApplyRequested: app.applyPendingPerformance()
        onPerformanceCancelRequested: app.cancelPendingPerformance()

        onSnapshotsReloadRequested: app.reloadSnapshots()
        onBackupRequested: (name) => app.requestBackup(name)
        onRestoreRequested: (snapshot, confirmed) => app.requestRestore(snapshot, confirmed)
    }
}
