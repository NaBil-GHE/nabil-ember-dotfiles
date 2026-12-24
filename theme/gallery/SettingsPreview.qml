pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../qml/NabilEmber"
import "../qml/NabilSettings"
import "../qml/NabilLauncher/launcherSearch.js" as Search
import "../qml/NabilSettings/settingsLogic.js" as Logic

// Isolated Ember Settings v2 preview. Every value in this file is mock data or
// pure validation from settingsLogic.js/launcherSearch.js. Production state,
// CLI communication and persistence live only in theme/settings/Settings.qml.
ColumnLayout {
    id: preview

    property string previewTheme: "ember"
    property bool lowResourceMode: false
    property string scenario: "normal"
    property bool showControls: true
    property int panelHeight: 720
    property string currentPage: "overview"
    property string lastAction: ""

    signal themeRequested(string id)
    signal lowResourceRequested(bool low)
    signal scenarioRequested(string id)

    property bool previewReady: false

    readonly property var scenarioOptions: [
        { id: "normal", label: "Normal" },
        { id: "loading", label: "Loading" },
        { id: "missing-capabilities", label: "Missing capabilities" },
        { id: "config-error", label: "Configuration error" },
        { id: "pending-changes", label: "Pending changes" },
        { id: "failed-operation", label: "Failed operation" },
        { id: "empty-backups", label: "Empty backup list" }
    ]
    readonly property var themeOptions: [
        { id: "ember", label: "Ember" },
        { id: "nordic", label: "Nordic" },
        { id: "minimal", label: "Minimal" },
        { id: "ice", label: "Ice" }
    ]
    readonly property string previewArtUrl: Qt.resolvedUrl("preview-art.svg")
    readonly property var mockWallpapers: [
        { index: 1, name: "ember-dusk.png", active: false },
        { index: 2, name: "obsidian-peaks.jpg", active: true },
        { index: 3, name: "nordic-fjord.webp", active: false }
    ]
    readonly property var mockApps: [
        { id: "app:dolphin.desktop", title: "Dolphin" },
        { id: "app:kate.desktop", title: "Kate" },
        { id: "app:konsole.desktop", title: "Konsole" },
        { id: "app:firefox.desktop", title: "Firefox" },
        { id: "app:org.kde.gwenview.desktop", title: "Gwenview" },
        { id: "app:org.kde.spectacle.desktop", title: "Spectacle" },
        { id: "app:systemsettings.desktop", title: "System Settings" },
        { id: "app:code.desktop", title: "Visual Studio Code" }
    ]
    readonly property var mockSnapshots: [
        "before-restore-2026-12-20_18-04-12",
        "nabil-ember-2026-12-18_09-30-00",
        "manual-clean-install"
    ]

    // Mock presentation state passed to the production SettingsPanel.
    property string emberVersion: "2.4.0"
    property bool metaLoading: false
    property bool metaLoaded: true
    property string metaError: ""
    property var capabilities: ({})
    property var components: ({})
    property var configStatus: ({})
    property var providers: []
    property bool cliAvailable: true
    property bool accentAvailable: true
    property bool focusToolAvailable: true

    property bool stateLoading: false
    property bool stateReady: true
    property string stateError: ""
    property string activeTheme: "ember"
    property string activePerformance: "balanced"
    property string wallpaperUrl: previewArtUrl
    property string wallpaperName: "obsidian-peaks.jpg"
    property bool focusMode: false
    property bool gamingMode: false
    property bool automaticAccent: false
    property string perfBeforeGaming: "balanced"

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
    property int wallpapersCount: 3

    property bool launcherLoaded: true
    property bool launcherLoading: false
    property string launcherError: ""
    property bool launcherHistoryEnabled: true
    property var launcherPinned: []
    property var launcherHistory: []
    property var launcherStateObj: Search.defaultState()
    property int launcherHistoryCount: 0
    property var launcherApps: []
    property bool launcherAppsLoading: false
    property bool launcherAppsLoaded: true
    property string launcherAppsError: ""

    property var snapshots: []
    property bool snapshotsLoading: false
    property bool snapshotsEmpty: false
    property string snapshotsError: ""
    property int snapshotsCount: 3

    property alias panel: settingsPanel

    spacing: EmberTokens.spaceLg

    function nextTheme(id) {
        const index = Logic.THEMES.indexOf(id)
        return Logic.THEMES[(index + 1) % Logic.THEMES.length]
    }

    function oppositePerformance(id) {
        return id === "low" ? "balanced" : "low"
    }

    function plain(value) {
        return JSON.parse(JSON.stringify(value))
    }

    function setLauncherState(next) {
        launcherStateObj = next
        launcherPinned = next.pinned
        launcherHistory = next.history
        launcherHistoryEnabled = next.historyEnabled
        launcherHistoryCount = next.history.length
    }

    function applyScenario(id) {
        preview.lastAction = ""
        preview.actionBusy = false
        preview.busyKind = ""
        preview.operationText = ""
        preview.actionNotice = ""
        preview.actionNoticeIsError = false
        preview.stateLoading = false
        preview.stateReady = true
        preview.stateError = ""
        preview.metaLoading = false
        preview.metaLoaded = true
        preview.metaError = ""
        preview.cliAvailable = true
        preview.accentAvailable = true
        preview.focusToolAvailable = true
        preview.pendingTheme = ""
        preview.failedTheme = ""
        preview.pendingPerformance = ""
        preview.failedPerformance = ""
        preview.focusPending = false
        preview.gamingPending = false
        preview.focusFailed = false
        preview.gamingFailed = false
        preview.wallpapersLoading = false
        preview.wallpapersEmpty = false
        preview.wallpapersError = ""
        preview.launcherLoaded = true
        preview.launcherLoading = false
        preview.launcherError = ""
        preview.launcherAppsLoading = false
        preview.launcherAppsLoaded = true
        preview.launcherAppsError = ""
        preview.snapshotsLoading = false
        preview.snapshotsEmpty = false
        preview.snapshotsError = ""

        preview.capabilities = {
            cli: true, qml: true, python: true, accent: true, launcherApps: true,
            focusTool: true, kreadconfig: true, systemSettings: true
        }
        preview.components = { hud: true, clock: true, media: true, controlCenter: true, launcher: true }
        preview.configStatus = { stateFile: true, stateDir: true, launcherConfig: true }
        preview.providers = [
            { id: "apps", label: "Installed applications", available: true, detail: "Native KDE application model" },
            { id: "actions", label: "Ember quick actions", available: true, detail: "Allowlisted Ember actions" },
            { id: "files", label: "Local files (Baloo)", available: true, detail: "Baloo file search is available." },
            { id: "settings", label: "System Settings", available: true, detail: "Native KRunner System Settings plugin" }
        ]

        preview.emberVersion = "2.4.0"
        preview.activeTheme = preview.previewTheme
        preview.activePerformance = preview.lowResourceMode ? "low" : "balanced"
        preview.wallpaperUrl = preview.previewArtUrl
        preview.wallpaperName = "obsidian-peaks.jpg"
        preview.focusMode = false
        preview.gamingMode = false
        preview.automaticAccent = false
        preview.perfBeforeGaming = preview.activePerformance
        preview.wallpapers = plain(preview.mockWallpapers)
        preview.wallpapersCount = preview.wallpapers.length
        preview.launcherPinned = ["app:dolphin.desktop", "action:settings"]
        preview.launcherHistory = [
            { id: "app:kate.desktop", count: 5, lastUsed: 1790000300000 },
            { id: "app:dolphin.desktop", count: 3, lastUsed: 1790000200000 },
            { id: "app:konsole.desktop", count: 2, lastUsed: 1790000100000 }
        ]
        preview.launcherStateObj = Search.sanitizeState({
            version: 1,
            pinned: preview.launcherPinned,
            history: preview.launcherHistory,
            historyEnabled: true
        })
        preview.launcherPinned = preview.launcherStateObj.pinned
        preview.launcherHistory = preview.launcherStateObj.history
        preview.launcherHistoryEnabled = preview.launcherStateObj.historyEnabled
        preview.launcherHistoryCount = preview.launcherStateObj.history.length
        preview.launcherApps = plain(preview.mockApps)
        preview.snapshots = plain(preview.mockSnapshots)
        preview.snapshotsCount = preview.snapshots.length
        preview.currentPage = "overview"

        if (id === "loading") {
            preview.stateLoading = true
            preview.stateReady = false
            preview.metaLoading = true
            preview.metaLoaded = false
            preview.activeTheme = ""
            preview.activePerformance = ""
            preview.wallpaperUrl = ""
            preview.wallpaperName = ""
            preview.wallpapersLoading = true
            preview.wallpapers = []
            preview.wallpapersCount = -1
            preview.launcherLoading = true
            preview.launcherLoaded = false
            preview.launcherAppsLoading = true
            preview.launcherAppsLoaded = false
            preview.launcherPinned = []
            preview.launcherHistory = []
            preview.launcherHistoryCount = 0
            preview.snapshotsLoading = true
            preview.snapshots = []
            preview.snapshotsCount = -1
            preview.capabilities = {}
            preview.components = {}
            preview.configStatus = {}
            preview.providers = []
        } else if (id === "missing-capabilities") {
            preview.accentAvailable = false
            preview.focusToolAvailable = false
            preview.capabilities = {
                cli: true, qml: true, python: false, accent: false, launcherApps: false,
                focusTool: false, kreadconfig: true, systemSettings: false
            }
            preview.components = { hud: false, clock: false, media: true, controlCenter: true, launcher: true }
            preview.providers = [
                { id: "apps", label: "Installed applications", available: true, detail: "Native KDE application model" },
                { id: "actions", label: "Ember quick actions", available: true, detail: "Allowlisted Ember actions" },
                { id: "files", label: "Local files (Baloo)", available: false, detail: "Baloo file indexing is disabled." },
                { id: "settings", label: "System Settings", available: false, detail: "KRunner System Settings plugin is not installed" }
            ]
            preview.launcherApps = []
            preview.launcherAppsLoaded = false
            preview.launcherAppsError = "The installed applications catalog needs python3 and launcher_apps.py."
            preview.currentPage = "appearance"
        } else if (id === "config-error") {
            preview.stateError = "Unexpected response from nabil-os ui-state."
            preview.stateReady = false
            preview.activeTheme = ""
            preview.activePerformance = ""
            preview.wallpaperUrl = ""
            preview.wallpaperName = ""
            preview.metaError = "Incomplete capability probe response (missing launcher_config)."
            preview.capabilities = {}
            preview.components = {}
            preview.configStatus = {}
            preview.providers = []
            preview.wallpapers = []
            preview.wallpapersCount = -1
            preview.wallpapersError = "Could not parse the wallpaper list."
            preview.launcherLoaded = false
            preview.launcherError = "Could not read ~/.config/nabil-ember-launcherrc."
            preview.launcherPinned = []
            preview.launcherHistory = []
            preview.launcherHistoryCount = 0
            preview.launcherApps = []
            preview.launcherAppsLoaded = false
            preview.launcherAppsError = "Could not load installed applications."
            preview.snapshots = []
            preview.snapshotsCount = -1
            preview.snapshotsError = "Could not list backups."
            preview.currentPage = "overview"
        } else if (id === "pending-changes") {
            preview.pendingTheme = nextTheme(preview.activeTheme)
            preview.pendingPerformance = oppositePerformance(preview.activePerformance)
            preview.currentPage = "appearance"
        } else if (id === "failed-operation") {
            preview.failedTheme = nextTheme(preview.activeTheme)
            preview.actionNotice = "Could not apply " + preview.failedTheme + ". Active theme remains " + preview.activeTheme + "."
            preview.actionNoticeIsError = true
            preview.currentPage = "appearance"
        } else if (id === "empty-backups") {
            preview.snapshots = []
            preview.snapshotsEmpty = true
            preview.snapshotsCount = 0
            preview.currentPage = "backup"
        }
    }

    onScenarioChanged: if (preview.previewReady) applyScenario(scenario)
    onPreviewThemeChanged: {
        if (!preview.previewReady) return
        if (preview.scenario === "loading" || preview.scenario === "config-error") return
        preview.activeTheme = preview.previewTheme
        if (preview.scenario === "pending-changes") preview.pendingTheme = nextTheme(preview.activeTheme)
        if (preview.scenario === "failed-operation") preview.failedTheme = nextTheme(preview.activeTheme)
    }
    onLowResourceModeChanged: {
        if (!preview.previewReady) return
        if (preview.scenario === "loading" || preview.scenario === "config-error") return
        preview.activePerformance = preview.lowResourceMode ? "low" : "balanced"
        if (preview.scenario === "pending-changes") preview.pendingPerformance = oppositePerformance(preview.activePerformance)
    }
    Component.onCompleted: {
        preview.previewReady = true
        applyScenario(scenario)
    }

    function navigateTo(id) {
        settingsPanel.navigate(id)
    }

    // --- Mock preview actions (never run commands or touch real files) ------
    function selectTheme(id) {
        if (!preview.stateReady || !preview.cliAvailable || preview.actionBusy) return
        const next = Logic.preferSelection({
            applied: preview.activeTheme,
            pending: preview.pendingTheme,
            failed: preview.failedTheme
        }, id, Logic.isValidTheme)
        preview.pendingTheme = next.pending
        preview.failedTheme = next.failed
        preview.lastAction = "theme-select:" + id
    }

    function applyTheme() {
        if (!preview.stateReady || !preview.cliAvailable || preview.actionBusy || preview.pendingTheme === "") return
        const requested = preview.pendingTheme
        preview.activeTheme = requested
        preview.pendingTheme = ""
        preview.failedTheme = ""
        preview.actionNotice = "Theme switched to " + requested + " (preview mock)."
        preview.actionNoticeIsError = false
        preview.lastAction = "theme-apply:" + requested
        preview.themeRequested(requested)
    }

    function cancelTheme() {
        const next = Logic.cancelSelection({
            applied: preview.activeTheme,
            pending: preview.pendingTheme,
            failed: preview.failedTheme
        })
        preview.pendingTheme = next.pending
        preview.failedTheme = next.failed
        preview.lastAction = "theme-cancel"
    }

    function selectPerformance(id) {
        if (!preview.stateReady || !preview.cliAvailable || preview.actionBusy) return
        const next = Logic.preferSelection({
            applied: preview.activePerformance,
            pending: preview.pendingPerformance,
            failed: preview.failedPerformance
        }, id, Logic.isValidPerformance)
        preview.pendingPerformance = next.pending
        preview.failedPerformance = next.failed
        preview.lastAction = "performance-select:" + id
    }

    function applyPerformance() {
        if (!preview.stateReady || !preview.cliAvailable || preview.actionBusy || preview.pendingPerformance === "") return
        const requested = preview.pendingPerformance
        preview.activePerformance = requested
        preview.pendingPerformance = ""
        preview.failedPerformance = ""
        preview.actionNotice = "Performance profile set to " + requested + " (preview mock)."
        preview.actionNoticeIsError = false
        preview.lastAction = "performance-apply:" + requested
        preview.lowResourceRequested(requested === "low")
    }

    function cancelPerformance() {
        const next = Logic.cancelSelection({
            applied: preview.activePerformance,
            pending: preview.pendingPerformance,
            failed: preview.failedPerformance
        })
        preview.pendingPerformance = next.pending
        preview.failedPerformance = next.failed
        preview.lastAction = "performance-cancel"
    }

    function chooseWallpaper(index) {
        if (!preview.stateReady || !preview.cliAvailable || preview.actionBusy) return
        const next = []
        for (let i = 0; i < preview.wallpapers.length; ++i) {
            const entry = preview.wallpapers[i]
            const active = entry.index === index
            next.push({ index: entry.index, name: entry.name, active: active })
            if (active) preview.wallpaperName = entry.name
        }
        preview.wallpapers = next
        preview.actionNotice = "Wallpaper switched to " + preview.wallpaperName + " (preview mock)."
        preview.actionNoticeIsError = false
        preview.lastAction = "wallpaper-select:" + index
    }

    function nextWallpaper() {
        if (preview.wallpapers.length === 0) return
        let activeIndex = 0
        for (let i = 0; i < preview.wallpapers.length; ++i) {
            if (preview.wallpapers[i].active) activeIndex = i
        }
        const next = preview.wallpapers[(activeIndex + 1) % preview.wallpapers.length]
        chooseWallpaper(next.index)
    }

    function resetAppearance() {
        if (!preview.stateReady || !preview.cliAvailable || !preview.accentAvailable || preview.actionBusy) return
        preview.activeTheme = "ember"
        preview.pendingTheme = ""
        preview.failedTheme = ""
        preview.automaticAccent = false
        preview.actionNotice = "Appearance defaults restored (preview mock)."
        preview.actionNoticeIsError = false
        preview.lastAction = "appearance-reset"
        preview.themeRequested("ember")
    }

    function toggleAccent(enabled) {
        if (!preview.stateReady || !preview.cliAvailable || !preview.accentAvailable || preview.actionBusy) return
        preview.automaticAccent = enabled
        preview.actionNotice = "Wallpaper accent " + (enabled ? "enabled" : "disabled") + " (preview mock)."
        preview.actionNoticeIsError = false
        preview.lastAction = "accent-toggle:" + enabled
    }

    function resetAccent() {
        if (!preview.stateReady || !preview.cliAvailable || !preview.accentAvailable || preview.actionBusy) return
        preview.automaticAccent = true
        preview.actionNotice = "Wallpaper accent override reset (preview mock)."
        preview.actionNoticeIsError = false
        preview.lastAction = "accent-reset"
    }

    function requestFocus(enabled) {
        if (!preview.stateReady || !preview.cliAvailable || !preview.focusToolAvailable || preview.actionBusy) return
        preview.focusMode = enabled
        preview.focusFailed = false
        preview.actionNotice = "Focus Mode " + (enabled ? "enabled" : "disabled") + " (preview mock)."
        preview.actionNoticeIsError = false
        preview.lastAction = "focus:" + enabled
    }

    function requestGaming(enabled) {
        if (!preview.stateReady || !preview.cliAvailable || preview.actionBusy) return
        if (enabled) {
            if (!preview.gamingMode) preview.perfBeforeGaming = preview.activePerformance
            preview.gamingMode = true
            preview.activePerformance = "low"
        } else {
            preview.gamingMode = false
            preview.activePerformance = preview.perfBeforeGaming
        }
        preview.gamingFailed = false
        preview.actionNotice = "Gaming Mode " + (enabled ? "enabled" : "disabled") + " (preview mock)."
        preview.actionNoticeIsError = false
        preview.lastAction = "gaming:" + enabled
    }

    function toggleHistory(enabled) {
        if (!preview.launcherLoaded || preview.actionBusy) return
        preview.setLauncherState(Search.setHistoryEnabled(preview.launcherStateObj, enabled))
        preview.lastAction = "launcher-history:" + enabled
    }

    function clearHistory() {
        if (!preview.launcherLoaded || preview.actionBusy) return
        preview.setLauncherState(Search.clearHistory(preview.launcherStateObj))
        preview.lastAction = "launcher-clear-history"
    }

    function pinItem(id, pinned) {
        if (!preview.launcherLoaded || preview.actionBusy) return
        if (pinned && preview.launcherPinned.length >= Search.MAX_PINNED && preview.launcherPinned.indexOf(id) === -1) return
        preview.setLauncherState(Search.setPinned(preview.launcherStateObj, id, pinned))
        preview.lastAction = "launcher-pin:" + id + ":" + pinned
    }

    function previewNotice(text, isError) {
        preview.actionNotice = text
        preview.actionNoticeIsError = !!isError
    }

    GlassCard {
        visible: preview.showControls
        Layout.fillWidth: true
        implicitHeight: controls.implicitHeight + EmberTokens.cardPadding * 2

        ColumnLayout {
            id: controls
            anchors.fill: parent
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Ember Settings Preview"
                caption: "Mock state only"
                titleSize: EmberTokens.typeTitle
            }

            Text {
                Layout.fillWidth: true
                text: "Isolated preview built from the production NabilSettings presentation components. Scenarios never run nabil-os, read real config files or modify themes, wallpapers, backups or launcher preferences."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm
                Text {
                    text: "Scenario"
                    color: EmberTokens.textMuted
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeCaption
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: EmberTokens.spaceXs
                    Repeater {
                        model: preview.scenarioOptions
                        GlassButton {
                            required property var modelData
                            compact: true
                            active: preview.scenario === modelData.id
                            text: modelData.label
                            accessibleName: "Preview scenario " + modelData.label
                            onClicked: {
                                preview.scenarioRequested(modelData.id)
                                preview.scenario = modelData.id
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm
                Text {
                    text: "Theme"
                    color: EmberTokens.textMuted
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeCaption
                }
                Repeater {
                    model: preview.themeOptions
                    GlassButton {
                        required property var modelData
                        compact: true
                        active: preview.previewTheme === modelData.id
                        text: modelData.label
                        accessibleName: "Preview theme " + modelData.label
                        onClicked: {
                            preview.themeRequested(modelData.id)
                            preview.previewTheme = modelData.id
                        }
                    }
                }
                GlassToggle {
                    text: "Low resource"
                    compact: true
                    checked: preview.lowResourceMode
                    onToggled: (value) => {
                        preview.lowResourceRequested(value)
                        preview.lowResourceMode = value
                    }
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: preview.panelHeight
        radius: EmberTokens.radiusLg
        color: EmberTokens.backgroundBase
        border.color: EmberTokens.borderRim
        border.width: EmberTokens.borderWidth
        clip: true

        SettingsPanel {
            id: settingsPanel
            anchors.fill: parent
            requestedPage: preview.currentPage
            emberVersion: preview.emberVersion
            metaLoading: preview.metaLoading
            metaLoaded: preview.metaLoaded
            metaError: preview.metaError
            capabilities: preview.capabilities
            components: preview.components
            configStatus: preview.configStatus
            providers: preview.providers
            cliAvailable: preview.cliAvailable
            accentAvailable: preview.accentAvailable
            focusToolAvailable: preview.focusToolAvailable
            stateLoading: preview.stateLoading
            stateReady: preview.stateReady
            stateError: preview.stateError
            activeTheme: preview.activeTheme
            activePerformance: preview.activePerformance
            wallpaperUrl: preview.wallpaperUrl
            wallpaperName: preview.wallpaperName
            focusMode: preview.focusMode
            gamingMode: preview.gamingMode
            automaticAccent: preview.automaticAccent
            pendingTheme: preview.pendingTheme
            failedTheme: preview.failedTheme
            pendingPerformance: preview.pendingPerformance
            failedPerformance: preview.failedPerformance
            focusPending: preview.focusPending
            gamingPending: preview.gamingPending
            focusFailed: preview.focusFailed
            gamingFailed: preview.gamingFailed
            actionBusy: preview.actionBusy
            busyKind: preview.busyKind
            operationText: preview.operationText
            actionNotice: preview.actionNotice
            actionNoticeIsError: preview.actionNoticeIsError
            wallpapers: preview.wallpapers
            wallpapersLoading: preview.wallpapersLoading
            wallpapersEmpty: preview.wallpapersEmpty
            wallpapersError: preview.wallpapersError
            wallpapersCount: preview.wallpapersCount
            launcherLoaded: preview.launcherLoaded
            launcherLoading: preview.launcherLoading
            launcherError: preview.launcherError
            launcherHistoryEnabled: preview.launcherHistoryEnabled
            launcherPinned: preview.launcherPinned
            launcherHistory: preview.launcherHistory
            launcherHistoryCount: preview.launcherHistoryCount
            launcherApps: preview.launcherApps
            launcherAppsLoading: preview.launcherAppsLoading
            launcherAppsLoaded: preview.launcherAppsLoaded
            launcherAppsError: preview.launcherAppsError
            snapshots: preview.snapshots
            snapshotsLoading: preview.snapshotsLoading
            snapshotsEmpty: preview.snapshotsEmpty
            snapshotsError: preview.snapshotsError
            snapshotsCount: preview.snapshotsCount

            onPageChanged: (id) => {
                preview.currentPage = id
                preview.lastAction = "page:" + id
            }
            onNoticeDismissed: {
                preview.actionNotice = ""
                preview.actionNoticeIsError = false
            }
            onStateRetryRequested: preview.previewNotice("Preview: state refresh is mock-only.", false)
            onMetaRetryRequested: preview.previewNotice("Preview: capability checks are mock-only.", false)
            onDesktopReloadRequested: preview.previewNotice("Preview: state refresh is mock-only.", false)
            onLauncherReloadRequested: preview.previewNotice("Preview: launcher data is mock-only.", false)
            onAboutReloadRequested: preview.previewNotice("Preview: installation checks are mock-only.", false)

            onThemePreviewRequested: (id) => preview.selectTheme(id)
            onAppearanceApplyRequested: preview.applyTheme()
            onAppearanceCancelRequested: preview.cancelTheme()
            onWallpaperNextRequested: preview.nextWallpaper()
            onWallpaperReloadRequested: preview.previewNotice("Preview: wallpaper list is mock-only.", false)
            onWallpaperSelected: (index) => preview.chooseWallpaper(index)
            onAccentToggleRequested: (enabled) => preview.toggleAccent(enabled)
            onAccentResetRequested: preview.resetAccent()
            onAppearanceResetRequested: preview.resetAppearance()

            onFocusRequested: (enabled) => preview.requestFocus(enabled)
            onGamingRequested: (enabled) => preview.requestGaming(enabled)

            onLauncherHistoryEnabledRequested: (enabled) => preview.toggleHistory(enabled)
            onLauncherClearHistoryRequested: preview.clearHistory()
            onLauncherPinRequested: (id, pinned) => preview.pinItem(id, pinned)

            onPerformancePreviewRequested: (id) => preview.selectPerformance(id)
            onPerformanceApplyRequested: preview.applyPerformance()
            onPerformanceCancelRequested: preview.cancelPerformance()

            onSnapshotsReloadRequested: preview.previewNotice("Preview: snapshot list is mock-only.", false)
            onBackupRequested: (name) => {
                const check = Logic.validateBackupName(name)
                if (!check.ok) preview.previewNotice(check.error, true)
                else preview.previewNotice("Preview only: nabil-os backup was not executed.", false)
            }
            onRestoreRequested: (snapshot, confirmed) => {
                const check = Logic.validateRestoreRequest(snapshot, preview.snapshots, confirmed, false)
                if (!check.ok) preview.previewNotice(check.error, true)
                else preview.previewNotice("Preview only: nabil-os restore was not executed.", false)
            }
        }
    }
}
