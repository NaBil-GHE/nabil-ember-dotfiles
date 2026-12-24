pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.kicker as Kicker
import org.kde.plasma.plasma5support as Plasma5Support
import "NabilEmber"
import "NabilLauncher"
import "NabilLauncher/launcherSearch.js" as Search

PlasmoidItem {
    id: root

    // ---------------------------------------------------------------------
    // Presentation state
    // ---------------------------------------------------------------------
    property string queryText: ""
    property string category: "all"
    property string recentMode: "recent"
    property var categories: []
    property string categorySignature: ""
    property var results: []
    property var pinnedItems: []
    property var recentItems: []
    property string errorText: ""
    property string noticeText: ""
    property bool noticeIsError: false

    // ---------------------------------------------------------------------
    // Cached provider data (never re-extracted from Kicker per keystroke)
    // ---------------------------------------------------------------------
    property var appItems: []
    property var actionItems: []
    property var runnerFileItems: []
    property var runnerSettingsItems: []
    property var baseItems: []
    property var allItems: []
    property var appMap: ({})
    property var actionMap: ({})
    property bool appsLoaded: false
    property bool appsDirty: false
    property bool runnerPending: false
    property string runnerQuery: ""
    property var runnerIds: []

    // Provider availability (probed once per session, then result-driven)
    property bool providersProbed: false
    property bool providersProbing: false
    property bool filesProviderAvailable: false
    property bool settingsProviderAvailable: false
    property bool nabilAvailable: false
    property bool settingsQmlAvailable: false
    property bool qmlAvailable: false
    property bool systemSettingsAvailable: false

    // Bounded local state (pinned apps/actions + optional launch history)
    property var state: Search.defaultState()
    property bool stateLoaded: false
    property bool stateDirty: false
    property bool stateReadStarted: false
    property bool stateSaving: false
    property bool stateSavePending: false
    property string stateRaw: ""
    property string lastStatePayload: ""
    property var pendingStateOps: []
    property int stateWriteRetries: 0

    // Request sequencing and duplicate-launch guard
    property int requestCounter: 0
    property int stateReadToken: 0
    property int persistToken: 0
    property int probeToken: 0
    property int actionToken: 0
    property bool launchGuard: false

    readonly property bool searching: queryText.trim().length > 0
    readonly property bool loadingState: errorText === "" && (
        (searching && results.length === 0 && runnerPending)
        || (!appsLoaded && results.length === 0)
    )

    readonly property var actionDefinitions: [
        {
            id: "action:settings",
            title: "Open Ember Settings",
            description: "Launch the Ember Settings window",
            keywords: ["ember", "settings", "preferences", "configure"],
            icon: "preferences-system",
            requires: "settings",
            command: 'nohup "$HOME/.local/bin/nabil-os" settings >/dev/null 2>&1 &'
        },
        {
            id: "action:theme:ember",
            title: "Switch theme: Ember",
            description: "Apply the Ember visual theme",
            keywords: ["theme", "ember", "appearance", "red"],
            icon: "preferences-desktop-theme",
            requires: "nabil",
            command: '"$HOME/.local/bin/nabil-os" theme ember'
        },
        {
            id: "action:theme:nordic",
            title: "Switch theme: Nordic",
            description: "Apply the Nordic visual theme",
            keywords: ["theme", "nordic", "appearance", "blue"],
            icon: "preferences-desktop-theme",
            requires: "nabil",
            command: '"$HOME/.local/bin/nabil-os" theme nordic'
        },
        {
            id: "action:theme:minimal",
            title: "Switch theme: Minimal",
            description: "Apply the Minimal visual theme",
            keywords: ["theme", "minimal", "appearance"],
            icon: "preferences-desktop-theme",
            requires: "nabil",
            command: '"$HOME/.local/bin/nabil-os" theme minimal'
        },
        {
            id: "action:theme:ice",
            title: "Switch theme: Ice",
            description: "Apply the Obsidian Ice visual theme",
            keywords: ["theme", "ice", "appearance", "blue"],
            icon: "preferences-desktop-theme",
            requires: "nabil",
            command: '"$HOME/.local/bin/nabil-os" theme ice'
        },
        {
            id: "action:perf:balanced",
            title: "Performance: Balanced",
            description: "Full visual polish with balanced resources",
            keywords: ["performance", "balanced", "mode"],
            icon: "dashboard-performance",
            requires: "nabil",
            command: '"$HOME/.local/bin/nabil-os" perf balanced'
        },
        {
            id: "action:perf:low",
            title: "Performance: Low Resource",
            description: "Disable nonessential visual effects",
            keywords: ["performance", "low", "resource", "battery"],
            icon: "battery-good",
            requires: "nabil",
            command: '"$HOME/.local/bin/nabil-os" perf low'
        },
        {
            id: "action:focus:on",
            title: "Focus Mode: On",
            description: "Suppress notifications while working",
            keywords: ["focus", "quiet", "notifications", "do not disturb"],
            icon: "notifications-disabled",
            requires: "nabil",
            command: '"$HOME/.local/bin/nabil-os" focus on'
        },
        {
            id: "action:focus:off",
            title: "Focus Mode: Off",
            description: "Restore notifications",
            keywords: ["focus", "notifications", "restore"],
            icon: "notifications",
            requires: "nabil",
            command: '"$HOME/.local/bin/nabil-os" focus off'
        },
        {
            id: "action:gaming:on",
            title: "Gaming Mode: On",
            description: "Optimize session responsiveness",
            keywords: ["gaming", "performance", "game"],
            icon: "applications-games",
            requires: "nabil",
            command: '"$HOME/.local/bin/nabil-os" gaming on'
        },
        {
            id: "action:gaming:off",
            title: "Gaming Mode: Off",
            description: "Restore normal performance mode",
            keywords: ["gaming", "performance", "restore"],
            icon: "applications-games",
            requires: "nabil",
            command: '"$HOME/.local/bin/nabil-os" gaming off'
        },
        {
            id: "action:system-settings",
            title: "Open KDE System Settings",
            description: "Open the native KDE System Settings",
            keywords: ["system", "settings", "kde", "configuration"],
            icon: "system-settings",
            requires: "systemsettings",
            command: 'nohup systemsettings >/dev/null 2>&1 &'
        }
    ]

    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: compactRepresentation

    // Native KDE installed-app model. The all-apps child model is cached and
    // rebuilt only when Kicker refreshes (KSycoca changes), never per query.
    Kicker.RootModel {
        id: rootModel
        appletInterface: root
        showAllApps: true
        showAllAppsCategorized: false
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: false

        onRefreshed: {
            loadTimeout.stop()
            root.appsLoaded = true
            root.appsDirty = false
            root.errorText = ""
            if (root.expanded) {
                root.rebuildAppCache()
            } else {
                root.appsDirty = true
            }
        }
    }

    // Native KRunner providers for local files (Baloo) and system settings.
    // The query is debounced, only runs while open, and the file runner is only
    // requested when the probe confirms Baloo is enabled and installed.
    Kicker.RunnerModel {
        id: runnerModel
        runners: root.runnerIds
        query: root.expanded ? root.runnerQuery : ""

        onQueryFinished: {
            if (!root.expanded) return
            if (runnerModel.query !== root.queryText.trim()) return
            if (root.queryText.trim() === "") {
                root.runnerPending = false
                return
            }
            root.runnerPending = false
            root.collectRunnerResults()
        }
    }

    Timer {
        id: runnerDebounce
        interval: 120
        repeat: false
        onTriggered: {
            if (!root.expanded) return
            const trimmed = root.queryText.trim()
            if (trimmed === "") {
                root.runnerQuery = ""
                root.runnerPending = false
                return
            }
            root.runnerPending = true
            root.runnerQuery = trimmed
        }
    }

    Timer {
        id: launchGuardTimer
        interval: 600
        repeat: false
        onTriggered: root.launchGuard = false
    }

    Timer {
        id: loadTimeout
        interval: 4000
        repeat: false
        onTriggered: {
            if (root.appsLoaded) return
            root.appsLoaded = true
            root.appsDirty = true
            root.errorText = "Could not load installed applications."
            root.updateAllItems()
            root.refreshView()
        }
    }

    Timer {
        id: saveDebounce
        interval: 180
        repeat: false
        onTriggered: {
            // Never overlap kwriteconfig6 processes. If a write is still in
            // flight, keep stateSavePending and let handleStateWrite restart
            // this debounce once it finishes.
            if (root.stateSaving || !root.stateSavePending) return
            root.stateSavePending = false
            root.writeState()
        }
    }

    // One-shot executable runner for persistence, provider probing and
    // allowlisted Ember actions. No polling and no per-keystroke shell spawns.
    Plasma5Support.DataSource {
        id: cmdRunner
        engine: "executable"

        onNewData: (sourceName, data) => {
            const code = data["exit code"]
            const out = (data["stdout"] || "").trim()
            const err = (data["stderr"] || "").trim()
            const token = root.tokenFrom(sourceName)

            if (sourceName.indexOf("nabil-state-read") !== -1) {
                root.handleStateRead(code, out, token)
            } else if (sourceName.indexOf("nabil-state-write") !== -1) {
                root.handleStateWrite(code, out, err, token)
            } else if (sourceName.indexOf("nabil-probe") !== -1) {
                root.handleProbe(code, out, token)
            } else if (sourceName.indexOf("nabil-action") !== -1) {
                root.handleAction(code, out, err, token)
            }
            disconnectSource(sourceName)
        }

        function run(cmd) {
            connectSource(cmd)
        }
    }

    // ---------------------------------------------------------------------
    // Helpers
    // ---------------------------------------------------------------------
    function nextToken() {
        root.requestCounter += 1
        return root.requestCounter
    }

    function tokenFrom(sourceName) {
        const m = String(sourceName).match(/# nabil-req=(\d+)/)
        return m ? parseInt(m[1], 10) : -1
    }

    function withToken(cmd, token, marker) {
        return cmd + " # " + marker + " # nabil-req=" + token
    }

    function shellQuote(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'"
    }

    function mapGet(map, key) {
        if (!map || !key) return null
        return Object.prototype.hasOwnProperty.call(map, key) ? map[key] : null
    }

    function normalizeFavoriteId(value) {
        let text = String(value || "").trim()
        if (text.indexOf("applications:") === 0)
            text = text.slice("applications:".length)
        return text
    }

    function basenameFromUrl(value) {
        let text = String(value || "")
        const slash = text.lastIndexOf("/")
        if (slash !== -1) text = text.slice(slash + 1)
        try {
            text = decodeURIComponent(text)
        } catch (e) {
            // Keep the raw basename when it is not valid percent-encoding.
        }
        return text
    }

    // Locale-independent classification of KRunner results. Native System
    // Settings results point at KCM desktop files under /usr/share/applications,
    // while Baloo file results are regular local file URLs.
    function looksLikeSettingsResult(url, base, normalized) {
        if (normalized !== "") return true
        const text = String(url || "")
        const lowerBase = String(base || "").toLowerCase()
        if (lowerBase.endsWith(".desktop")) {
            if (lowerBase.indexOf("kcm_") === 0) return true
            if (text.indexOf("applications:") === 0) return true
            if (/\/applications\/[^/]+\.desktop$/i.test(text)) return true
        }
        return false
    }

    function truncateOneLine(value) {
        const text = String(value || "")
        const nl = text.indexOf("\n")
        return nl === -1 ? text : text.slice(0, nl)
    }

    function cloneItem(item, extra) {
        const copy = {}
        if (item && typeof item === "object") {
            for (const key in item) {
                if (Object.prototype.hasOwnProperty.call(item, key))
                    copy[key] = item[key]
            }
        }
        if (extra && typeof extra === "object") {
            for (const key in extra) {
                if (Object.prototype.hasOwnProperty.call(extra, key))
                    copy[key] = extra[key]
            }
        }
        return copy
    }

    function isPinnedId(id) {
        return root.state.pinned.indexOf(id) !== -1
    }

    function unavailableItem(id, extra) {
        return cloneItem({
            id: id,
            category: "apps",
            title: Search.fallbackTitleFromId(id),
            description: "Unavailable",
            icon: "application-x-executable",
            badge: "App",
            keywords: [],
            genericName: "",
            unavailable: true,
            pinnable: true
        }, extra)
    }

    // ---------------------------------------------------------------------
    // Async command responses
    // ---------------------------------------------------------------------
    function handleStateRead(code, out, token) {
        if (token !== root.stateReadToken) return
        const parsed = code === 0 ? Search.parseState(out) : Search.defaultState()
        if (!root.stateDirty) root.state = parsed
        if (code === 0) root.stateRaw = String(out || "").trim()
        root.stateLoaded = true
        root.refreshView()
    }

    function applyStateOp(base, op) {
        if (!op || typeof op !== "object") return base
        if (op.type === "pin")
            return Search.setPinned(base, op.id, op.pinned === true)
        if (op.type === "launch")
            return Search.recordLaunch(base, op.id, op.at)
        if (op.type === "clear")
            return Search.clearHistory(base)
        if (op.type === "history")
            return Search.setHistoryEnabled(base, op.enabled === true)
        return base
    }

    function applyPendingStateOps(base) {
        let merged = base
        for (let i = 0; i < root.pendingStateOps.length; ++i)
            merged = root.applyStateOp(merged, root.pendingStateOps[i])
        return Search.sanitizeState(merged)
    }

    function handleStateWrite(code, out, err, token) {
        if (token !== root.persistToken) return
        root.stateSaving = false
        if (code === 0) {
            root.stateRaw = root.lastStatePayload
            root.pendingStateOps = []
            root.stateWriteRetries = 0
        } else if (code === 3 && String(out).indexOf("NABIL_LAUNCHER_CONFLICT") === 0) {
            const newline = String(out).indexOf("\n")
            const currentRaw = newline === -1 ? "" : String(out).slice(newline + 1)
            const current = Search.parseState(currentRaw)
            if (root.stateWriteRetries < 2) {
                root.stateWriteRetries += 1
                root.stateRaw = currentRaw.trim()
                root.state = root.applyPendingStateOps(current)
                root.refreshView()
                root.writeState()
                return
            }
            root.stateRaw = currentRaw.trim()
            root.state = current
            root.pendingStateOps = []
            root.stateWriteRetries = 0
            console.warn("Ember Launcher: launcher preferences changed concurrently")
            root.noticeText = "Launcher preferences changed concurrently and could not be saved safely."
            root.noticeIsError = true
            root.refreshView()
        } else {
            root.pendingStateOps = []
            root.stateWriteRetries = 0
            console.warn("Ember Launcher: could not persist launcher state: " + (err || out || code))
            root.noticeText = "Could not save launcher preferences."
            root.noticeIsError = true
        }
        if (root.stateSavePending)
            saveDebounce.restart()
    }

    function handleProbe(code, out, token) {
        if (token !== root.probeToken) return
        root.providersProbing = false
        if (code !== 0 || out === "") {
            root.providersProbed = false
            return
        }
        const values = {}
        const lines = out.split("\n")
        for (let i = 0; i < lines.length; ++i) {
            const eq = lines[i].indexOf("=")
            if (eq > 0) values[lines[i].slice(0, eq)] = lines[i].slice(eq + 1)
        }
        const filesNow = values.files === "1" || root.runnerFileItems.length > 0
        root.filesProviderAvailable = filesNow
        root.settingsProviderAvailable = values.settings === "1" || root.runnerSettingsItems.length > 0
        root.nabilAvailable = values.nabil === "1"
        root.settingsQmlAvailable = values.settings_qml === "1"
        root.qmlAvailable = values.qml === "1"
        root.systemSettingsAvailable = values.systemsettings === "1"
        root.providersProbed = true
        const ids = []
        if (filesNow) ids.push("baloosearch")
        if (values.settings === "1") ids.push("krunner_systemsettings")
        root.runnerIds = ids
        root.rebuildActionItems()
        root.rebuildCategories()
        root.rebuildResults()
        if (root.expanded && root.queryText.trim() !== "" && ids.length > 0
                && root.runnerQuery !== "") {
            // Re-run the active query now that KRunner providers are configured.
            root.runnerQuery = ""
            root.runnerPending = true
            runnerDebounce.restart()
        }
    }

    function handleAction(code, out, err, token) {
        if (token !== root.actionToken) return
        if (code === 0) {
            root.noticeText = ""
            root.noticeIsError = false
            return
        }
        const detail = err !== "" ? err : (out !== "" ? out : "Action failed")
        root.noticeText = "Action failed: " + root.truncateOneLine(detail)
        root.noticeIsError = true
    }

    // ---------------------------------------------------------------------
    // Persistence (bounded JSON in the XDG config directory)
    // ---------------------------------------------------------------------
    function readState() {
        if (root.stateReadStarted) return
        root.stateReadStarted = true
        const token = root.nextToken()
        root.stateReadToken = token
        const readScript = 'cur=""; if command -v kreadconfig6 >/dev/null 2>&1; then cur=$(kreadconfig6 --file "$1" --group Launcher --key state 2>/dev/null || true); elif [ -f "$1" ]; then if grep -q "^state=" "$1"; then cur=$(sed -n "s/^state=//p" "$1" | head -n 1); else cur=$(cat "$1"); fi; fi; printf "%s" "$cur"'
        const cmd = 'cfg="${XDG_CONFIG_HOME:-$HOME/.config}/nabil-ember-launcherrc"; '
            + 'lock="${cfg}.nabil.lock"; mkdir -p "${cfg%/*}"; '
            + 'if command -v flock >/dev/null 2>&1; then '
            + 'flock -w 3 "$lock" sh -c ' + root.shellQuote(readScript) + ' sh "$cfg"; '
            + 'else sh -c ' + root.shellQuote(readScript) + ' sh "$cfg"; fi'
        cmdRunner.run(root.withToken(cmd, token, "nabil-state-read"))
    }

    function saveState() {
        root.stateSavePending = true
        saveDebounce.restart()
    }

    function writeState() {
        if (root.pendingStateOps.length === 0)
            return
        const json = Search.serializeState(root.state)
        if (json === root.stateRaw) {
            root.pendingStateOps = []
            root.stateWriteRetries = 0
            return
        }
        const token = root.nextToken()
        root.persistToken = token
        root.stateSaving = true
        root.lastStatePayload = json
        const writeScript = 'cfg="$1"; expected="$2"; payload="$3"; cur=""; if command -v kreadconfig6 >/dev/null 2>&1; then cur=$(kreadconfig6 --file "$cfg" --group Launcher --key state 2>/dev/null || true); elif [ -f "$cfg" ]; then if grep -q "^state=" "$cfg"; then cur=$(sed -n "s/^state=//p" "$cfg" | head -n 1); else cur=$(cat "$cfg"); fi; fi; if [ "$cur" != "$expected" ]; then printf "NABIL_LAUNCHER_CONFLICT\\n%s" "$cur"; exit 3; fi; if command -v kwriteconfig6 >/dev/null 2>&1; then kwriteconfig6 --file "$cfg" --group Launcher --key state --type string "$payload" || exit 1; else mkdir -p "${cfg%/*}" && tmp="$cfg.tmp.$$" && (umask 077; printf "%s\\n" "$payload" > "$tmp") && mv "$tmp" "$cfg" || exit 1; fi'
        const cmd = 'cfg="${XDG_CONFIG_HOME:-$HOME/.config}/nabil-ember-launcherrc"; '
            + 'lock="${cfg}.nabil.lock"; mkdir -p "${cfg%/*}"; '
            + 'if command -v flock >/dev/null 2>&1; then '
            + 'flock -w 3 "$lock" sh -c ' + root.shellQuote(writeScript) + ' sh "$cfg" '
            + root.shellQuote(root.stateRaw) + ' ' + root.shellQuote(json) + '; '
            + 'else sh -c ' + root.shellQuote(writeScript) + ' sh "$cfg" '
            + root.shellQuote(root.stateRaw) + ' ' + root.shellQuote(json) + '; fi'
        cmdRunner.run(root.withToken(cmd, token, "nabil-state-write"))
    }

    function probeProviders() {
        if (root.providersProbing || root.providersProbed) return
        root.providersProbing = true
        const token = root.nextToken()
        root.probeToken = token
        const cmd = 'files=0; has_baloo_plugin=0; has_baloo_service=0; settings=0; nabil=0; settings_qml=0; qml=0; systemsettings=0; '
            + 'for p in /usr/share/krunner/dbusplugins/plasma-runner-baloosearch.desktop '
            + '/usr/lib/*/qt6/plugins/kf6/krunner/krunner_baloosearch.so '
            + '/usr/lib/qt6/plugins/kf6/krunner/krunner_baloosearch.so '
            + '/usr/lib64/qt6/plugins/kf6/krunner/krunner_baloosearch.so; do '
            + 'if [ -f "$p" ]; then has_baloo_plugin=1; break; fi; done; '
            + 'for p in /usr/share/dbus-1/services/org.kde.runners.baloo.service '
            + '/usr/lib/*/libexec/baloorunner /usr/libexec/baloorunner '
            + '/usr/lib/*/qt6/plugins/kf6/krunner/krunner_baloosearch.so; do '
            + 'if [ -f "$p" ]; then has_baloo_service=1; break; fi; done; '
            + 'if [ "$has_baloo_plugin" = "1" ] && [ "$has_baloo_service" = "1" ] '
            + '&& command -v balooctl6 >/dev/null 2>&1 '
            + '&& timeout 2 balooctl6 status >/dev/null 2>&1; then files=1; fi; '
            + 'for p in /usr/lib/*/qt6/plugins/kf6/krunner/krunner_systemsettings.so '
            + '/usr/lib/qt6/plugins/kf6/krunner/krunner_systemsettings.so '
            + '/usr/lib64/qt6/plugins/kf6/krunner/krunner_systemsettings.so; do '
            + 'if [ -f "$p" ]; then settings=1; break; fi; done; '
            + '[ -x "$HOME/.local/bin/nabil-os" ] && nabil=1; '
            + '[ -f "$HOME/.local/share/nabil-ember/settings/Settings.qml" ] && settings_qml=1; '
            + 'if command -v qml6 >/dev/null 2>&1 || [ -x /usr/lib/qt6/bin/qml6 ] '
            + '|| [ -x /usr/lib64/qt6/bin/qml6 ]; then qml=1; fi; '
            + 'if command -v systemsettings >/dev/null 2>&1; then systemsettings=1; fi; '
            + 'printf "files=%s\\nsettings=%s\\nnabil=%s\\nsettings_qml=%s\\nqml=%s\\nsystemsettings=%s\\n" '
            + '"$files" "$settings" "$nabil" "$settings_qml" "$qml" "$systemsettings"'
        cmdRunner.run(root.withToken(cmd, token, "nabil-probe"))
    }

    // ---------------------------------------------------------------------
    // Provider caches
    // ---------------------------------------------------------------------
    function updateAllItems() {
        root.baseItems = root.appItems.concat(root.actionItems)
        root.allItems = root.baseItems.concat(root.runnerFileItems, root.runnerSettingsItems)
    }

    function rebuildAppCache() {
        const all = rootModel.modelForRow(0)
        if (!all) {
            root.appItems = []
            root.appMap = ({})
            root.errorText = "Could not load installed applications."
            root.updateAllItems()
            root.refreshView()
            return
        }
        const items = []
        const map = {}
        const count = all.count || 0
        for (let i = 0; i < count; ++i) {
            const idx = all.index(i, 0)
            if (all.data(idx, 260) === true) continue
            const display = String(all.data(idx, 0) || "")
            const decoration = String(all.data(idx, 1) || "")
            const description = String(all.data(idx, 257) || "")
            const favoriteId = String(all.data(idx, 259) || "")
            const normalized = root.normalizeFavoriteId(favoriteId)
            let appId = normalized !== "" ? "app:" + normalized : ""
            if (appId === "") {
                const slug = Search.normalizeText(display).replace(/[^a-z0-9]+/g, "-")
                appId = slug !== "" ? "app:desktop:" + slug : "app:row:" + i
            }
            if (root.mapGet(map, appId)) continue
            const item = Search.prepareItem({
                id: appId,
                dedupeKey: appId,
                category: "apps",
                title: display !== "" ? display : Search.fallbackTitleFromId(favoriteId),
                genericName: "",
                description: description,
                keywords: [],
                icon: decoration !== "" ? decoration : "application-x-executable",
                badge: "App",
                pinnable: true,
                _source: "kicker",
                _row: i
            })
            items.push(item)
            map[appId] = item
        }
        root.appItems = items
        root.appMap = map
        root.errorText = ""
        root.updateAllItems()
        root.refreshView()
    }

    function isActionAvailable(def) {
        if (!def) return false
        if (def.requires === "settings")
            return root.nabilAvailable && root.settingsQmlAvailable && root.qmlAvailable
        if (def.requires === "nabil")
            return root.nabilAvailable
        if (def.requires === "systemsettings")
            return root.systemSettingsAvailable
        return false
    }

    function findActionDefinition(id) {
        for (let i = 0; i < root.actionDefinitions.length; ++i) {
            if (root.actionDefinitions[i].id === id)
                return root.actionDefinitions[i]
        }
        return null
    }

    function rebuildActionItems() {
        const items = []
        const map = {}
        for (let i = 0; i < root.actionDefinitions.length; ++i) {
            const def = root.actionDefinitions[i]
            if (!root.isActionAvailable(def)) continue
            const item = Search.prepareItem({
                id: def.id,
                dedupeKey: def.id,
                category: "actions",
                title: def.title,
                genericName: "",
                description: def.description,
                keywords: def.keywords,
                icon: def.icon,
                badge: "Action",
                pinnable: true,
                _source: "action",
                _actionId: def.id
            })
            items.push(item)
            map[def.id] = item
        }
        root.actionItems = items
        root.actionMap = map
        root.updateAllItems()
    }

    function collectRunnerResults() {
        const files = []
        const settings = []
        const seenFiles = {}
        const seenSettings = {}
        const groupCount = runnerModel.count || 0
        for (let i = 0; i < groupCount; ++i) {
            const sub = runnerModel.modelForRow(i)
            if (!sub) continue
            const count = sub.count || 0
            for (let j = 0; j < count; ++j) {
                const idx = sub.index(j, 0)
                const display = String(sub.data(idx, 0) || "")
                const decoration = String(sub.data(idx, 1) || "")
                const description = String(sub.data(idx, 257) || "")
                const favoriteId = String(sub.data(idx, 259) || "")
                const url = String(sub.data(idx, 266) || "")
                const normalized = root.normalizeFavoriteId(favoriteId)
                const base = root.basenameFromUrl(url)
                const isSettings = root.looksLikeSettingsResult(url, base, normalized)

                if (isSettings) {
                    const id = normalized !== ""
                        ? "settings:" + normalized
                        : (base !== "" ? "settings:" + base : "settings:" + (url !== "" ? url : Search.normalizeText(display)))
                    const dedupeKey = normalized !== "" ? "app:" + normalized : (base !== "" ? "app:" + base : id)
                    if (seenSettings[dedupeKey]) continue
                    seenSettings[dedupeKey] = true
                    settings.push(Search.prepareItem({
                        id: id,
                        dedupeKey: dedupeKey,
                        category: "settings",
                        title: display !== "" ? display : Search.fallbackTitleFromId(id),
                        genericName: "",
                        description: description,
                        keywords: [],
                        icon: decoration !== "" ? decoration : "system-settings",
                        badge: "Settings",
                        pinnable: false,
                        _source: "runner",
                        _runnerGroupRow: i,
                        _runnerRow: j
                    }))
                } else {
                    const id = url !== "" ? "file:" + url : "file:" + Search.normalizeText(display + "|" + description)
                    if (seenFiles[id]) continue
                    seenFiles[id] = true
                    files.push(Search.prepareItem({
                        id: id,
                        dedupeKey: id,
                        category: "files",
                        title: display !== "" ? display : "File",
                        genericName: "",
                        description: description,
                        keywords: [],
                        icon: decoration !== "" ? decoration : "text-x-generic",
                        badge: "File",
                        pinnable: false,
                        _source: "runner",
                        _runnerGroupRow: i,
                        _runnerRow: j
                    }))
                }
            }
        }
        root.runnerFileItems = files
        root.runnerSettingsItems = settings
        if (files.length > 0) root.filesProviderAvailable = true
        if (settings.length > 0) root.settingsProviderAvailable = true
        root.updateAllItems()
        root.rebuildCategories()
        root.rebuildResults()
    }

    // ---------------------------------------------------------------------
    // View projection
    // ---------------------------------------------------------------------
    function rebuildCategories() {
        const list = [
            { id: "all", label: "All", available: true },
            { id: "apps", label: "Apps", count: root.appItems.length, available: true }
        ]
        if (root.actionItems.length > 0)
            list.push({ id: "actions", label: "Actions", count: root.actionItems.length, available: true })
        if (root.filesProviderAvailable)
            list.push({ id: "files", label: "Files", available: true })
        if (root.settingsProviderAvailable)
            list.push({ id: "settings", label: "Settings", available: true })

        // Rebuild only when availability/counts actually change so the category
        // bar is not reset on every query.
        let signature = ""
        for (let i = 0; i < list.length; ++i) {
            const entry = list[i]
            signature += entry.id + ":" + (entry.count === undefined ? "" : entry.count) + "|"
        }
        if (signature !== root.categorySignature) {
            root.categorySignature = signature
            root.categories = list
        }

        let valid = false
        for (let j = 0; j < list.length; ++j) {
            if (list[j].id === root.category) {
                valid = true
                break
            }
        }
        if (!valid && root.category !== "all")
            root.category = "all"
    }

    function rebuildPinned() {
        const items = []
        const pinned = root.state.pinned
        for (let i = 0; i < pinned.length; ++i) {
            const id = pinned[i]
            const resolved = root.mapGet(root.appMap, id) || root.mapGet(root.actionMap, id)
            if (resolved) {
                items.push(root.cloneItem(resolved, { pinned: true }))
            } else {
                items.push(root.unavailableItem(id, { pinned: true }))
            }
        }
        root.pinnedItems = items
    }

    function rebuildRecent() {
        if (!root.state.historyEnabled) {
            root.recentItems = []
            return
        }
        const ids = root.recentMode === "frequent"
            ? Search.frequentAppIds(root.state, 8)
            : Search.recentAppIds(root.state, 8)
        const items = []
        for (let i = 0; i < ids.length; ++i) {
            const id = ids[i]
            const resolved = root.mapGet(root.appMap, id)
            if (resolved) {
                items.push(root.cloneItem(resolved, { pinned: root.isPinnedId(id) }))
            } else {
                items.push(root.unavailableItem(id, { pinned: root.isPinnedId(id) }))
            }
        }
        root.recentItems = items
    }

    function rebuildResults() {
        const ranked = Search.rankItems(root.allItems, root.queryText, root.category, {
            limit: Search.DEFAULT_LIMIT
        })
        for (let i = 0; i < ranked.length; ++i) {
            const item = ranked[i]
            item.pinned = root.isPinnedId(item.id)
            item.pinnable = item.category === "apps" || item.category === "actions"
        }
        root.results = ranked
    }

    function refreshView() {
        root.rebuildCategories()
        root.rebuildPinned()
        root.rebuildRecent()
        root.rebuildResults()
    }

    // ---------------------------------------------------------------------
    // State mutations
    // ---------------------------------------------------------------------
    function queueStateOp(op) {
        root.pendingStateOps.push(op)
        root.stateDirty = true
        root.saveState()
    }

    function togglePin(item) {
        if (!item || !item.id) return
        if (item.category !== "apps" && item.category !== "actions") return
        if (item.unavailable === true && !root.isPinnedId(item.id)) return
        const pinned = !root.isPinnedId(item.id)
        const next = Search.setPinned(root.state, item.id, pinned)
        if (Search.serializeState(next) === Search.serializeState(root.state)) return
        root.state = next
        root.queueStateOp({ type: "pin", id: item.id, pinned: pinned })
        root.refreshView()
    }

    function recordAppLaunch(item) {
        if (!item || item.category !== "apps") return
        if (!root.state.historyEnabled) return
        const at = Date.now()
        root.state = Search.recordLaunch(root.state, item.id, at)
        root.queueStateOp({ type: "launch", id: item.id, at: at })
    }

    function clearHistory() {
        root.state = Search.clearHistory(root.state)
        root.queueStateOp({ type: "clear" })
        root.refreshView()
    }

    function setHistoryEnabled(enabled) {
        root.state = Search.setHistoryEnabled(root.state, enabled)
        root.queueStateOp({ type: "history", enabled: enabled === true })
        root.refreshView()
    }

    // ---------------------------------------------------------------------
    // Activation
    // ---------------------------------------------------------------------
    function activateItem(item) {
        if (!item || item.unavailable === true) return
        if (root.launchGuard) return
        root.launchGuard = true
        launchGuardTimer.restart()

        if (item.category === "apps" && item._source === "kicker") {
            const all = rootModel.modelForRow(0)
            const row = item._row
            if (!all || typeof row !== "number" || row < 0 || row >= all.count) {
                root.noticeText = "Application is no longer available."
                root.noticeIsError = true
                root.appsDirty = true
                root.launchGuard = false
                launchGuardTimer.stop()
                return
            }
            const launched = all.trigger(row, "", null)
            if (launched === false) {
                root.noticeText = "Could not launch " + item.title + "."
                root.noticeIsError = true
                root.launchGuard = false
                launchGuardTimer.stop()
                return
            }
            root.recordAppLaunch(item)
            root.expanded = false
        } else if (item.category === "actions") {
            root.executeAction(item)
        } else if (item.category === "files" || item.category === "settings") {
            const sub = runnerModel.modelForRow(item._runnerGroupRow)
            const row = item._runnerRow
            if (!sub || typeof row !== "number" || row < 0 || row >= sub.count) {
                root.noticeText = "Result is no longer available."
                root.noticeIsError = true
                root.launchGuard = false
                launchGuardTimer.stop()
                return
            }
            const launched = sub.trigger(row, "", null)
            if (launched === false) {
                root.noticeText = "Could not open " + item.title + "."
                root.noticeIsError = true
                root.launchGuard = false
                launchGuardTimer.stop()
                return
            }
            root.expanded = false
        } else {
            root.launchGuard = false
            launchGuardTimer.stop()
        }
    }

    function executeAction(item) {
        const def = root.findActionDefinition(item._actionId || item.id)
        if (!def || !root.isActionAvailable(def)) {
            root.noticeText = "Action is not available."
            root.noticeIsError = true
            root.launchGuard = false
            launchGuardTimer.stop()
            return
        }
        const token = root.nextToken()
        root.actionToken = token
        root.noticeText = ""
        root.noticeIsError = false
        cmdRunner.run(root.withToken(def.command, token, "nabil-action"))
        root.expanded = false
    }

    // ---------------------------------------------------------------------
    // Lifecycle
    // ---------------------------------------------------------------------
    function handleOpened() {
        root.queryText = ""
        root.category = "all"
        root.noticeText = ""
        root.noticeIsError = false
        if (!root.stateReadStarted)
            root.readState()
        if (!root.providersProbed && !root.providersProbing)
            root.probeProviders()
        if (!root.appsLoaded) {
            loadTimeout.restart()
            rootModel.refresh()
        } else if (root.appsDirty || root.errorText !== "") {
            root.appsDirty = false
            root.rebuildAppCache()
        }
        root.refreshView()
        Qt.callLater(function() {
            if (launcherPanel) launcherPanel.focusSearch()
        })
    }

    function handleClosed() {
        runnerDebounce.stop()
        root.runnerQuery = ""
        root.runnerPending = false
        root.runnerFileItems = []
        root.runnerSettingsItems = []
        root.allItems = root.baseItems
    }

    function retryLoad() {
        root.errorText = ""
        root.appsLoaded = false
        root.appsDirty = false
        loadTimeout.restart()
        rootModel.refresh()
        if (!root.providersProbed && !root.providersProbing)
            root.probeProviders()
        if (root.expanded && root.queryText.trim() !== "") {
            root.runnerPending = true
            runnerDebounce.restart()
        }
        root.refreshView()
    }

    onQueryTextChanged: {
        runnerDebounce.stop()
        root.runnerQuery = ""
        root.runnerPending = root.expanded && root.queryText.trim() !== ""
        root.runnerFileItems = []
        root.runnerSettingsItems = []
        root.allItems = root.baseItems
        root.rebuildResults()
        if (root.expanded && root.runnerPending)
            runnerDebounce.restart()
    }

    onCategoryChanged: root.rebuildResults()
    onRecentModeChanged: root.rebuildRecent()

    onExpandedChanged: {
        if (expanded) root.handleOpened()
        else root.handleClosed()
    }

    Component.onCompleted: {
        root.updateAllItems()
        root.refreshView()
        if (root.expanded) root.handleOpened()
    }

    compactRepresentation: Item {
        id: compactRoot
        Layout.minimumWidth: 38
        Layout.preferredWidth: 38
        Layout.fillHeight: true

        GlassPill {
            anchors.centerIn: compactRoot
            width: 34
            height: Math.min(compactRoot.height - 6, 32)
            hovered: compactMouse.containsMouse
            active: root.expanded

            Text {
                anchors.centerIn: parent
                text: "N"
                color: EmberTokens.crimson
                font.family: EmberTokens.fontUi
                font.pixelSize: 15
                font.bold: true
            }
        }

        MouseArea {
            id: compactMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            Accessible.role: Accessible.Button
            Accessible.name: "Open Ember Launcher"
            onClicked: root.expanded = !root.expanded
        }
    }

    fullRepresentation: LauncherPanel {
        id: launcherPanel
        active: root.expanded
        opacity: root.expanded ? 1 : 0
        Behavior on opacity {
            enabled: EmberTokens.animNormal > 0 && root.visible
            NumberAnimation { duration: EmberTokens.animNormal }
        }
        Layout.minimumWidth: 320
        Layout.minimumHeight: 420
        Layout.preferredWidth: 432
        Layout.preferredHeight: 600

        query: root.queryText
        category: root.category
        categories: root.categories
        results: root.results
        pinnedItems: root.pinnedItems
        recentItems: root.recentItems
        recentMode: root.recentMode
        historyEnabled: root.state.historyEnabled
        loading: root.loadingState
        errorText: root.errorText
        noticeText: root.noticeText
        noticeIsError: root.noticeIsError

        onQueryEdited: (text) => {
            root.noticeText = ""
            root.noticeIsError = false
            root.queryText = text
        }
        onCategorySelected: (id) => {
            root.category = id
        }
        onItemActivated: (item) => root.activateItem(item)
        onPinToggled: (item) => root.togglePin(item)
        onRecentModeSelected: (mode) => {
            root.recentMode = mode
        }
        onClearHistoryRequested: root.clearHistory()
        onHistoryEnabledToggled: (enabled) => root.setHistoryEnabled(enabled)
        onRetryRequested: root.retryLoad()
        onCloseRequested: root.expanded = false
    }
}
