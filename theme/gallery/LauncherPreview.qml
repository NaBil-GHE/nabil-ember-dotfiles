pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../qml/NabilEmber"
import "../qml/NabilLauncher"
import "../qml/NabilLauncher/launcherSearch.js" as Search

// Isolated Ember Smart Launcher preview. Every app/action/file/setting shown
// here is a mock fixture owned by the preview; production models, persistence
// and command execution live only in the Plasmoid controller.
ColumnLayout {
    id: preview

    property string previewTheme: "ember"
    property bool lowResourceMode: false
    property string scenario: "normal"
    property bool showControls: true
    property int panelWidth: 432
    property int panelHeight: 0
    property string lastAction: ""

    signal themeRequested(string id)
    signal lowResourceRequested(bool low)
    signal scenarioRequested(string id)
    signal panelWidthRequested(int width)

    property bool previewReady: false
    property string queryText: ""
    property string category: "all"
    property string recentMode: "recent"
    property bool loading: false
    property string errorText: ""
    property bool largeCollection: false
    property bool filesAvailable: true
    property var state: Search.defaultState()
    property var allItems: []
    property var results: []
    property var pinnedItems: []
    property var recentItems: []
    property var categories: []
    property int selectedIndex: 0

    function resultCount() {
        return panel.results.length
    }

    function currentSelection() {
        return panel.selectedIndex
    }

    function focusSearch() {
        panel.focusSearch()
    }

    function queryEditRequested(text) {
        preview.handleQueryEdited(text)
    }

    function stepCategory(direction) {
        panel.stepCategory(direction)
    }

    function moveSelection(delta) {
        panel.moveSelection(delta)
    }

    readonly property var scenarioOptions: [
        { id: "normal", label: "Normal" },
        { id: "search", label: "Search" },
        { id: "actions", label: "Actions" },
        { id: "no-results", label: "No results" },
        { id: "no-files", label: "No files" },
        { id: "loading", label: "Loading" },
        { id: "error", label: "Error" },
        { id: "history-off", label: "History off" },
        { id: "large", label: "Large list" }
    ]
    readonly property var themeOptions: [
        { id: "ember", label: "Ember" },
        { id: "nordic", label: "Nordic" },
        { id: "minimal", label: "Minimal" },
        { id: "ice", label: "Ice" }
    ]

    spacing: EmberTokens.spaceLg

    readonly property var baseFixtures: [
        { id: "app:org.kde.dolphin.desktop", category: "apps", title: "Dolphin", genericName: "File Manager", description: "Manage your files and folders", keywords: ["files", "folders", "file manager"], icon: "system-file-manager" },
        { id: "app:org.kde.konsole.desktop", category: "apps", title: "Konsole", genericName: "Terminal Emulator", description: "Terminal emulator by KDE", keywords: ["terminal", "shell", "command line"], icon: "utilities-terminal" },
        { id: "app:org.kde.kate.desktop", category: "apps", title: "Kate", genericName: "Advanced Text Editor", description: "Multi-document text editor", keywords: ["editor", "text", "code"], icon: "accessories-text-editor" },
        { id: "app:org.kde.gwenview.desktop", category: "apps", title: "Gwenview", genericName: "Image Viewer", description: "Fast and simple image viewer", keywords: ["photos", "images", "viewer"], icon: "view-preview" },
        { id: "app:org.kde.spectacle.desktop", category: "apps", title: "Spectacle", genericName: "Screenshot Tool", description: "Capture desktop screenshots", keywords: ["screenshot", "capture", "screen"], icon: "view-preview" },
        { id: "app:org.kde.systemsettings.desktop", category: "apps", title: "System Settings", genericName: "System Settings", description: "Configure desktop and hardware", keywords: ["settings", "preferences", "configuration"], icon: "system-settings" },
        { id: "app:firefox.desktop", category: "apps", title: "Firefox", genericName: "Web Browser", description: "Browse the web", keywords: ["browser", "internet", "web"], icon: "internet-web-browser" },
        { id: "app:org.kde.ark.desktop", category: "apps", title: "Ark", genericName: "Archive Manager", description: "Work with compressed archives", keywords: ["zip", "archive", "extract"], icon: "package-x-generic" },
        { id: "app:org.kde.kcalc.desktop", category: "apps", title: "KCalc", genericName: "Calculator", description: "Scientific calculator", keywords: ["math", "calculator", "numbers"], icon: "accessories-calculator" },
        { id: "app:org.kde.okular.desktop", category: "apps", title: "Okular", genericName: "Document Viewer", description: "View PDF and document files", keywords: ["pdf", "document", "reader"], icon: "application-pdf" },
        { id: "app:org.kde.kdenlive.desktop", category: "apps", title: "Kdenlive", genericName: "Video Editor", description: "Non-linear video editor", keywords: ["video", "edit", "movie"], icon: "video-x-generic" },
        { id: "app:org.kde.elisa.desktop", category: "apps", title: "Elisa", genericName: "Music Player", description: "Simple music player", keywords: ["music", "audio", "player"], icon: "audio-x-generic" },

        { id: "action:settings", category: "actions", title: "Open Ember Settings", description: "Launch the Ember Settings window", keywords: ["ember", "settings", "preferences"], icon: "preferences-system", badge: "Action", shortcut: "nabil-os settings" },
        { id: "action:theme:ember", category: "actions", title: "Switch theme: Ember", description: "Apply the Ember visual theme", keywords: ["theme", "ember", "appearance"], icon: "preferences-desktop-theme", badge: "Action" },
        { id: "action:theme:nordic", category: "actions", title: "Switch theme: Nordic", description: "Apply the Nordic visual theme", keywords: ["theme", "nordic", "appearance"], icon: "preferences-desktop-theme", badge: "Action" },
        { id: "action:theme:minimal", category: "actions", title: "Switch theme: Minimal", description: "Apply the Minimal visual theme", keywords: ["theme", "minimal", "appearance"], icon: "preferences-desktop-theme", badge: "Action" },
        { id: "action:theme:ice", category: "actions", title: "Switch theme: Ice", description: "Apply the Obsidian Ice visual theme", keywords: ["theme", "ice", "appearance"], icon: "preferences-desktop-theme", badge: "Action" },
        { id: "action:perf:balanced", category: "actions", title: "Performance: Balanced", description: "Full visual polish with balanced resources", keywords: ["performance", "balanced", "mode"], icon: "dashboard-performance", badge: "Action" },
        { id: "action:perf:low", category: "actions", title: "Performance: Low Resource", description: "Disable nonessential visual effects", keywords: ["performance", "low", "resource", "battery"], icon: "battery-good", badge: "Action" },
        { id: "action:focus:on", category: "actions", title: "Focus Mode: On", description: "Reduce distractions while working", keywords: ["focus", "do not disturb", "quiet"], icon: "notifications-disabled", badge: "Action" },
        { id: "action:focus:off", category: "actions", title: "Focus Mode: Off", description: "Restore notifications", keywords: ["focus", "notifications", "quiet"], icon: "notifications", badge: "Action" },
        { id: "action:gaming:on", category: "actions", title: "Gaming Mode: On", description: "Optimize session responsiveness", keywords: ["gaming", "performance", "game"], icon: "applications-games", badge: "Action" },
        { id: "action:gaming:off", category: "actions", title: "Gaming Mode: Off", description: "Restore normal performance mode", keywords: ["gaming", "performance", "restore"], icon: "applications-games", badge: "Action" },
        { id: "action:system-settings", category: "actions", title: "Open KDE System Settings", description: "Open the native KDE System Settings", keywords: ["system", "settings", "kde"], icon: "system-settings", badge: "Action", shortcut: "systemsettings" },

        { id: "file:/home/nabil/Documents/ember-notes.md", category: "files", title: "ember-notes.md", description: "~/Documents", keywords: ["notes", "ember", "markdown"], icon: "text-x-generic", badge: "File" },
        { id: "file:/home/nabil/Pictures/ember-wallpaper.png", category: "files", title: "ember-wallpaper.png", description: "~/Pictures", keywords: ["wallpaper", "ember", "image"], icon: "image-x-generic", badge: "File" },

        { id: "settings:kcm_desktoppaths", category: "settings", title: "Locations", description: "Location for Personal Files", keywords: ["locations", "folders", "settings"], icon: "system-file-manager", badge: "Settings" },
        { id: "settings:kcm_componentchooser", category: "settings", title: "Default Applications", description: "Choose default applications for common tasks", keywords: ["default", "applications", "settings"], icon: "preferences-desktop-default-applications", badge: "Settings" }
    ]

    function extraFixtures() {
        const extras = []
        const labels = ["Alpha", "Beacon", "Cinder", "Drift", "Ember", "Forge", "Glimmer", "Harbor", "Ion", "Juniper"]
        for (let i = 0; i < 84; ++i) {
            const label = labels[i % labels.length] + " Tool " + String(i + 1).padStart(2, "0")
            extras.push({
                id: "app:mock-tool-" + i + ".desktop",
                category: "apps",
                title: label,
                genericName: "Preview Utility",
                description: "Synthetic preview item " + (i + 1),
                keywords: ["mock", "preview", "tool"],
                icon: "applications-utilities"
            })
        }
        return extras
    }

    function prepareCollection() {
        const raw = []
        const base = preview.baseFixtures
        for (let i = 0; i < base.length; ++i) raw.push(base[i])
        if (preview.largeCollection) {
            const extras = preview.extraFixtures()
            for (let j = 0; j < extras.length; ++j) raw.push(extras[j])
        }
        const mapped = []
        for (let k = 0; k < raw.length; ++k) {
            const source = raw[k]
            if (source.category === "files" && !preview.filesAvailable) continue
            const copy = Search.prepareItem(source)
            copy.pinned = Search.isPinned(preview.state, copy.id)
            mapped.push(copy)
        }
        preview.allItems = mapped
    }

    function recomputeCategories() {
        const counts = { all: 0, apps: 0, actions: 0, files: 0, settings: 0 }
        for (let i = 0; i < preview.allItems.length; ++i) {
            const item = preview.allItems[i]
            counts.all += 1
            if (counts[item.category] !== undefined) counts[item.category] += 1
        }
        const list = [
            { id: "all", label: "All", count: counts.all, available: true },
            { id: "apps", label: "Apps", count: counts.apps, available: true },
            { id: "actions", label: "Actions", count: counts.actions, available: true }
        ]
        if (preview.filesAvailable) list.push({ id: "files", label: "Files", count: counts.files, available: true })
        list.push({ id: "settings", label: "Settings", count: counts.settings, available: true })
        preview.categories = list
        if (preview.category === "files" && !preview.filesAvailable)
            preview.category = "all"
    }

    function resolveItem(id) {
        for (let i = 0; i < preview.allItems.length; ++i) {
            if (preview.allItems[i].id === id) return preview.allItems[i]
        }
        return null
    }

    function recomputeResults() {
        preview.results = Search.rankItems(preview.allItems, preview.queryText, preview.category, { limit: 60 })
        if (preview.selectedIndex >= preview.results.length)
            preview.selectedIndex = preview.results.length > 0 ? preview.results.length - 1 : -1
    }

    function recomputePinned() {
        const pinned = []
        for (let i = 0; i < preview.state.pinned.length; ++i) {
            const id = preview.state.pinned[i]
            const resolved = preview.resolveItem(id)
            if (resolved) {
                pinned.push(resolved)
            } else {
                pinned.push({
                    id: id,
                    category: "apps",
                    title: Search.fallbackTitleFromId(id),
                    description: "Unavailable",
                    icon: "application-x-executable",
                    pinned: true,
                    unavailable: true
                })
            }
        }
        preview.pinnedItems = pinned
    }

    function recomputeRecent() {
        if (!preview.state.historyEnabled) {
            preview.recentItems = []
            return
        }
        const ids = preview.recentMode === "frequent"
            ? Search.frequentAppIds(preview.state, 8)
            : Search.recentAppIds(preview.state, 8)
        const items = []
        for (let i = 0; i < ids.length; ++i) {
            const resolved = preview.resolveItem(ids[i])
            if (resolved && resolved.category === "apps") {
                items.push(resolved)
            } else if (!resolved) {
                items.push({
                    id: ids[i],
                    category: "apps",
                    title: Search.fallbackTitleFromId(ids[i]),
                    description: "Unavailable",
                    icon: "application-x-executable",
                    unavailable: true
                })
            }
        }
        preview.recentItems = items
    }

    function recomputeAll() {
        preview.prepareCollection()
        preview.recomputeCategories()
        preview.recomputePinned()
        preview.recomputeRecent()
        preview.recomputeResults()
    }

    function applyScenario(id) {
        preview.lastAction = ""
        preview.queryText = ""
        preview.category = "all"
        preview.recentMode = "recent"
        preview.loading = false
        preview.errorText = ""
        preview.largeCollection = false
        preview.filesAvailable = true
        preview.state = {
            version: Search.STATE_VERSION,
            pinned: [
                "app:org.kde.dolphin.desktop",
                "app:org.kde.konsole.desktop",
                "app:org.kde.kate.desktop",
                "action:settings"
            ],
            history: [
                { id: "app:org.kde.dolphin.desktop", count: 6, lastUsed: 3000 },
                { id: "app:org.kde.kate.desktop", count: 3, lastUsed: 2000 },
                { id: "app:org.kde.konsole.desktop", count: 2, lastUsed: 1000 }
            ],
            historyEnabled: true
        }

        if (id === "search") {
            preview.queryText = "dolph"
        } else if (id === "actions") {
            preview.category = "actions"
        } else if (id === "no-results") {
            preview.queryText = "zzzz-not-found"
        } else if (id === "no-files") {
            preview.filesAvailable = false
            preview.queryText = "ember"
        } else if (id === "loading") {
            preview.loading = true
            preview.queryText = "dolph"
        } else if (id === "error") {
            preview.errorText = "Could not load installed applications."
        } else if (id === "history-off") {
            preview.state = Search.setHistoryEnabled(preview.state, false)
        } else if (id === "large") {
            preview.largeCollection = true
            preview.state.pinned = ["app:org.kde.dolphin.desktop", "app:org.kde.konsole.desktop"]
        }
        preview.recomputeAll()
    }

    function handleQueryEdited(text) {
        preview.queryText = text
        preview.selectedIndex = 0
        preview.recomputeResults()
    }

    function handleCategorySelected(id) {
        preview.category = id
        preview.selectedIndex = 0
        preview.recomputeResults()
    }

    function handleActivation(item) {
        if (!item) return
        if (item.category === "apps") {
            preview.state = Search.recordLaunch(preview.state, item.id, 5000 + preview.state.history.length)
            preview.lastAction = "Launch: " + item.title
            preview.recomputeAll()
        } else if (item.category === "actions") {
            preview.lastAction = "Mock action: " + item.id.replace("action:", "")
        } else if (item.category === "files") {
            preview.lastAction = "Mock open: " + item.title
        } else if (item.category === "settings") {
            preview.lastAction = "Mock setting: " + item.title
        }
    }

    function handlePinToggle(item) {
        if (!item) return
        preview.state = Search.togglePinned(preview.state, item.id)
        preview.lastAction = Search.isPinned(preview.state, item.id)
            ? "Pinned: " + item.title
            : "Unpinned: " + item.title
        preview.recomputeAll()
    }

    function handleHistoryEnabled(enabled) {
        preview.state = Search.setHistoryEnabled(preview.state, enabled)
        preview.lastAction = enabled ? "History enabled" : "History disabled"
        preview.recomputeAll()
    }

    function handleClearHistory() {
        preview.state = Search.clearHistory(preview.state)
        preview.lastAction = "History cleared"
        preview.recomputeAll()
    }

    Component.onCompleted: {
        preview.previewReady = true
        preview.applyScenario(preview.scenario)
    }
    onScenarioChanged: if (preview.previewReady) preview.applyScenario(scenario)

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
                text: "Ember Smart Launcher v2 Preview"
                caption: "Isolated mock fixtures"
                titleSize: EmberTokens.typeTitle
            }

            Text {
                Layout.fillWidth: true
                text: "Preview data and actions are isolated from the live Plasmoid. No live desktop models, persistence, commands or application launches run here."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            GridLayout {
                Layout.fillWidth: true
                columns: preview.width < 460 ? 2 : 5
                columnSpacing: EmberTokens.spaceSm
                rowSpacing: EmberTokens.spaceSm

                Repeater {
                    model: preview.scenarioOptions

                    delegate: GlassButton {
                        required property var modelData
                        Layout.fillWidth: true
                        compact: true
                        text: modelData.label
                        accessibleName: "Preview launcher scenario " + modelData.label
                        active: preview.scenario === modelData.id
                        onClicked: preview.scenarioRequested(modelData.id)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                GlassButton {
                    text: "Search 'dolph'"
                    accessibleName: "Preview search query"
                    compact: true
                    active: preview.queryText === "dolph"
                    onClicked: {
                        preview.queryText = "dolph"
                        preview.category = "all"
                        preview.selectedIndex = 0
                        preview.recomputeResults()
                    }
                }
                GlassButton {
                    text: "Clear query"
                    accessibleName: "Preview clear search query"
                    compact: true
                    onClicked: {
                        preview.queryText = ""
                        preview.category = "all"
                        preview.selectedIndex = 0
                        preview.recomputeResults()
                    }
                }
                Item { Layout.fillWidth: true }
                Text {
                    Layout.maximumWidth: Math.max(80, preview.width * 0.34)
                    visible: preview.lastAction !== ""
                    text: preview.lastAction
                    color: EmberTokens.textMuted
                    font.family: EmberTokens.fontMono
                    font.pixelSize: EmberTokens.typeCaption
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignRight
                    textFormat: Text.PlainText
                }
            }

            Flow {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                Repeater {
                    model: preview.themeOptions

                    delegate: GlassButton {
                        required property var modelData
                        compact: true
                        text: modelData.label
                        accessibleName: "Preview theme " + modelData.label
                        active: preview.previewTheme === modelData.id
                        onClicked: preview.themeRequested(modelData.id)
                    }
                }

                GlassButton {
                    compact: true
                    text: "Balanced"
                    accessibleName: "Preview balanced performance mode"
                    active: !preview.lowResourceMode
                    onClicked: preview.lowResourceRequested(false)
                }
                GlassButton {
                    compact: true
                    text: "Low resource"
                    accessibleName: "Preview low resource performance mode"
                    active: preview.lowResourceMode
                    onClicked: preview.lowResourceRequested(true)
                }
                GlassButton {
                    compact: true
                    text: "Narrow"
                    accessibleName: "Preview narrow launcher panel"
                    active: preview.panelWidth < 340
                    onClicked: preview.panelWidthRequested(320)
                }
                GlassButton {
                    compact: true
                    text: "Default"
                    accessibleName: "Preview default launcher panel"
                    active: preview.panelWidth >= 340 && preview.panelWidth < 420
                    onClicked: preview.panelWidthRequested(432)
                }
                GlassButton {
                    compact: true
                    text: "Wide"
                    accessibleName: "Preview wide launcher panel"
                    active: preview.panelWidth >= 420
                    onClicked: preview.panelWidthRequested(480)
                }
            }
        }
    }

    LauncherPanel {
        id: panel
        objectName: "launcherPanel"
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: preview.panelWidth
        Layout.minimumWidth: preview.panelWidth
        Layout.maximumWidth: preview.panelWidth
        Layout.preferredHeight: preview.panelHeight > 0
            ? preview.panelHeight
            : (preview.showControls ? 560 : 600)

        active: true
        query: preview.queryText
        category: preview.category
        categories: preview.categories
        results: preview.results
        pinnedItems: preview.pinnedItems
        recentItems: preview.recentItems
        recentMode: preview.recentMode
        historyEnabled: preview.state.historyEnabled
        loading: preview.loading
        errorText: preview.errorText

        onQueryEdited: (text) => preview.handleQueryEdited(text)
        onCategorySelected: (id) => preview.handleCategorySelected(id)
        onItemActivated: (item) => preview.handleActivation(item)
        onPinToggled: (item) => preview.handlePinToggle(item)
        onRecentModeSelected: (mode) => {
            preview.recentMode = mode
            preview.recomputeRecent()
        }
        onClearHistoryRequested: preview.handleClearHistory()
        onHistoryEnabledToggled: (enabled) => preview.handleHistoryEnabled(enabled)
        onRetryRequested: {
            preview.loading = false
            preview.errorText = ""
            preview.lastAction = "Mock retry requested"
            preview.recomputeAll()
        }
        onCloseRequested: preview.lastAction = "Close requested"
    }
}
