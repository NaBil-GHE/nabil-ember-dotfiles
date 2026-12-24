pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import "../NabilEmber"
import "settingsLogic.js" as Logic

Item {
    id: root

    // Navigation. `requestedPage` lets a parent drive navigation without
    // breaking internal `currentPage` updates made by keyboard/mouse clicks.
    property string currentPage: "overview"
    property string requestedPage: "overview"

    // Installation metadata (read-only probe)
    property string emberVersion: ""
    property bool metaLoading: false
    property bool metaLoaded: false
    property string metaError: ""
    property var capabilities: ({})
    property var components: ({})
    property var configStatus: ({})
    property var providers: []
    property bool cliAvailable: false
    property bool accentAvailable: false
    property bool focusToolAvailable: false

    // Confirmed nabil-os ui-state
    property bool stateLoading: false
    property bool stateReady: false
    property string stateError: ""
    property string activeTheme: ""
    property string activePerformance: ""
    property string wallpaperUrl: ""
    property string wallpaperName: ""
    property bool focusMode: false
    property bool gamingMode: false
    property bool automaticAccent: false

    // Pending / failed selections
    property string pendingTheme: ""
    property string failedTheme: ""
    property string pendingPerformance: ""
    property string failedPerformance: ""
    property bool focusPending: false
    property bool gamingPending: false
    property bool focusFailed: false
    property bool gamingFailed: false

    // Shared operation status
    property bool actionBusy: false
    property string busyKind: ""
    property string operationText: ""
    property string actionNotice: ""
    property bool actionNoticeIsError: false

    // Appearance data
    property var wallpapers: []
    property bool wallpapersLoading: false
    property bool wallpapersEmpty: false
    property string wallpapersError: ""
    property int wallpapersCount: -1

    // Launcher data
    property bool launcherLoaded: false
    property bool launcherLoading: false
    property string launcherError: ""
    property bool launcherHistoryEnabled: true
    property var launcherPinned: []
    property var launcherHistory: []
    property var launcherApps: []
    property bool launcherAppsLoading: false
    property bool launcherAppsLoaded: false
    property string launcherAppsError: ""
    property int launcherHistoryCount: 0

    // Backup data
    property var snapshots: []
    property bool snapshotsLoading: false
    property bool snapshotsEmpty: false
    property string snapshotsError: ""
    property int snapshotsCount: -1

    // Signals forwarded to the controller
    signal pageChanged(string id)
    signal stateRetryRequested()
    signal noticeDismissed()

    signal themePreviewRequested(string id)
    signal appearanceApplyRequested()
    signal appearanceCancelRequested()
    signal wallpaperNextRequested()
    signal wallpaperReloadRequested()
    signal wallpaperSelected(int index)
    signal accentToggleRequested(bool enabled)
    signal accentResetRequested()
    signal appearanceResetRequested()

    signal focusRequested(bool enabled)
    signal gamingRequested(bool enabled)
    signal desktopReloadRequested()
    signal metaRetryRequested()

    signal launcherReloadRequested()
    signal launcherHistoryEnabledRequested(bool enabled)
    signal launcherClearHistoryRequested()
    signal launcherPinRequested(string id, bool pinned)

    signal performancePreviewRequested(string id)
    signal performanceApplyRequested()
    signal performanceCancelRequested()

    signal snapshotsReloadRequested()
    signal backupRequested(string name)
    signal restoreRequested(string snapshot, bool confirmed)
    signal aboutReloadRequested()

    readonly property bool narrow: width < 820
    readonly property var pages: [
        { id: "overview", label: "Overview", caption: "Confirmed state" },
        { id: "appearance", label: "Appearance", caption: "Theme & wallpaper" },
        { id: "desktop", label: "Desktop", caption: "Focus & gaming" },
        { id: "widgets", label: "Widgets", caption: "Plasmoids" },
        { id: "launcher", label: "Launcher", caption: "Pins & history" },
        { id: "performance", label: "Performance", caption: "Profiles" },
        { id: "backup", label: "Backup & Restore", caption: "Snapshots" },
        { id: "about", label: "About", caption: "Version" }
    ]

    function isValidPage(id) {
        for (var i = 0; i < pages.length; ++i) {
            if (pages[i].id === id) return true
        }
        return false
    }

    function navigate(id) {
        const target = Logic.normalizePage(id)
        if (target !== currentPage) {
            currentPage = target
            pageChanged(target)
        }
        return target
    }

    function activeNav() {
        return root.narrow ? narrowNav : nav
    }

    function focusNavigation() {
        return root.activeNav().focusFirst()
    }

    function focusNavigationPage(id) {
        return root.activeNav().focusPage(id)
    }

    function focusPageContent() {
        if (!contentLoader.item) return
        if (typeof contentLoader.item.forceActiveFocus === "function")
            contentLoader.item.forceActiveFocus()
    }

    function themeLabel(id) {
        for (var i = 0; i < 4; ++i) {
            var key = Logic.THEMES[i]
            if (key === id) {
                return ({ ember: "Ember", nordic: "Nordic", minimal: "Minimal", ice: "Obsidian Ice" })[key]
            }
        }
        return ""
    }

    function performanceLabel(id) {
        return id === "low" ? "Low Resource" : (id === "balanced" ? "Balanced" : "")
    }

    onRequestedPageChanged: {
        if (Logic.normalizePage(requestedPage) !== currentPage)
            navigate(requestedPage)
    }

    onCurrentPageChanged: {
        if (scroll) {
            scroll.contentY = 0
            root.focusPageContent()
        }
    }

    // Keep keyboard focus visible while tabbing through scrollable pages.
    Connections {
        target: root.Window.window
        function onActiveFocusItemChanged() {
            root.ensureFocusedVisible()
        }
    }

    function isDescendant(item, ancestor) {
        var node = item
        while (node) {
            if (node === ancestor) return true
            node = node.parent
        }
        return false
    }

    function ensureFocusedVisible() {
        if (!scroll || !scroll.contentItem) return
        var focused = root.Window.activeFocusItem
        if (!focused || !isDescendant(focused, scroll.contentItem)) return
        var point = focused.mapToItem(scroll.contentItem, 0, 0)
        var margin = EmberTokens.spaceLg
        var top = scroll.contentY
        var bottom = top + scroll.height
        var maxY = Math.max(0, scroll.contentHeight - scroll.height)
        if (point.y < top + margin) {
            scroll.contentY = Math.min(maxY, Math.max(0, point.y - margin))
        } else if (point.y + focused.height > bottom - margin) {
            scroll.contentY = Math.max(0, Math.min(maxY,
                point.y + focused.height - scroll.height + margin))
        }
    }

    Rectangle {
        anchors.fill: parent
        color: EmberTokens.backgroundBase
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Compact header
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: headerRow.implicitHeight + EmberTokens.spaceMd * 2
            color: "transparent"

            RowLayout {
                id: headerRow
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: EmberTokens.spaceLg
                anchors.rightMargin: EmberTokens.spaceLg
                spacing: EmberTokens.spaceSm

                GlassSectionHeader {
                    Layout.fillWidth: true
                    text: "Ember Settings"
                    caption: root.emberVersion !== "" ? "v" + root.emberVersion : ""
                    titleSize: EmberTokens.typeHeading
                }

                RowLayout {
                    visible: !root.narrow
                    spacing: EmberTokens.spaceMd

                    GlassStatusIndicator {
                        status: root.activeTheme !== "" ? "accent" : "neutral"
                        text: root.stateLoading && !root.stateReady
                            ? "Loading…"
                            : (root.activeTheme !== "" ? root.themeLabel(root.activeTheme) : "Unavailable")
                        accessibleName: "Active theme " + text
                    }

                    GlassStatusIndicator {
                        status: root.activePerformance === "low"
                            ? "warn"
                            : (root.activePerformance !== "" ? "ok" : "neutral")
                        text: root.stateLoading && !root.stateReady
                            ? "Loading…"
                            : (root.activePerformance !== "" ? root.performanceLabel(root.activePerformance) : "Unavailable")
                        accessibleName: "Performance profile " + text
                    }
                }

                Text {
                    visible: root.actionBusy
                    text: root.operationText !== "" ? root.operationText : "Working…"
                    color: EmberTokens.statusInfo
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeCaption
                    elide: Text.ElideRight
                    Layout.maximumWidth: root.narrow ? 110 : 220
                    textFormat: Text.PlainText
                    Accessible.role: Accessible.StaticText
                    Accessible.name: text
                }
            }
        }

        GlassDivider { Layout.fillWidth: true }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 120

            SettingsNav {
                id: nav
                visible: !root.narrow
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.leftMargin: EmberTokens.spaceLg
                anchors.topMargin: EmberTokens.spaceLg
                anchors.bottomMargin: EmberTokens.spaceLg
                width: 208
                pages: root.pages
                currentPage: root.currentPage
                horizontal: false
                onPageSelected: (id) => root.navigate(id)
            }

            SettingsNav {
                id: narrowNav
                visible: root.narrow
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: EmberTokens.spaceLg
                anchors.rightMargin: EmberTokens.spaceLg
                anchors.topMargin: EmberTokens.spaceMd
                height: 46
                pages: root.pages
                currentPage: root.currentPage
                horizontal: true
                onPageSelected: (id) => root.navigate(id)
            }

            Flickable {
                id: scroll
                anchors.left: root.narrow ? parent.left : nav.right
                anchors.leftMargin: root.narrow ? EmberTokens.spaceLg : EmberTokens.spaceLg
                anchors.right: parent.right
                anchors.rightMargin: EmberTokens.spaceLg
                anchors.top: root.narrow ? narrowNav.bottom : parent.top
                anchors.topMargin: root.narrow ? EmberTokens.spaceMd : EmberTokens.spaceLg
                anchors.bottom: parent.bottom
                anchors.bottomMargin: EmberTokens.spaceLg
                contentWidth: width
                contentHeight: contentColumn.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick

                ColumnLayout {
                    id: contentColumn
                    width: scroll.width
                    spacing: EmberTokens.spaceMd

                    SettingsStatusBanner {
                        Layout.fillWidth: true
                        visible: root.stateError !== ""
                        kind: "error"
                        title: "Confirmed state unavailable"
                        message: root.stateError
                        actionText: "Retry"
                        onActionTriggered: root.stateRetryRequested()
                    }

                    SettingsStatusBanner {
                        Layout.fillWidth: true
                        visible: root.actionNotice !== ""
                        kind: root.actionNoticeIsError ? "error" : "success"
                        title: root.actionNoticeIsError ? "Operation failed" : "Done"
                        message: root.actionNotice
                        dismissible: true
                        onDismissRequested: root.noticeDismissed()
                    }

                    Loader {
                        id: contentLoader
                        Layout.fillWidth: true
                        active: true
                        sourceComponent: {
                            switch (root.currentPage) {
                            case "appearance": return appearanceComponent
                            case "desktop": return desktopComponent
                            case "widgets": return widgetsComponent
                            case "launcher": return launcherComponent
                            case "performance": return performanceComponent
                            case "backup": return backupComponent
                            case "about": return aboutComponent
                            default: return overviewComponent
                            }
                        }
                        onItemChanged: if (item) root.focusPageContent()
                    }
                }
            }
        }
    }

    Component {
        id: overviewComponent

        SettingsOverviewPage {
            emberVersion: root.emberVersion
            activeTheme: root.activeTheme
            activePerformance: root.activePerformance
            focusMode: root.focusMode
            gamingMode: root.gamingMode
            automaticAccent: root.automaticAccent
            wallpaperName: root.wallpaperName
            stateLoaded: root.stateReady
            stateLoading: root.stateLoading
            metaLoading: root.metaLoading
            metaError: root.metaError
            capabilities: root.capabilities
            components: root.components
            configStatus: root.configStatus
            wallpapersCount: root.wallpapersCount
            wallpapersLoading: root.wallpapersLoading
            snapshotsCount: root.snapshotsCount
            snapshotsLoading: root.snapshotsLoading
            launcherHistoryCount: root.launcherHistoryCount
            launcherLoaded: root.launcherLoaded
            onNavigateRequested: (id) => root.navigate(id)
            onReloadRequested: root.metaRetryRequested()
        }
    }

    Component {
        id: appearanceComponent

        SettingsAppearancePage {
            stateLoaded: root.stateReady
            stateLoading: root.stateLoading
            cliAvailable: root.cliAvailable
            accentAvailable: root.accentAvailable
            actionBusy: root.actionBusy
            operationText: root.operationText
            activeTheme: root.activeTheme
            pendingTheme: root.pendingTheme
            failedTheme: root.failedTheme
            activePerformance: root.activePerformance
            wallpaperUrl: root.wallpaperUrl
            wallpaperName: root.wallpaperName
            wallpapers: root.wallpapers
            wallpapersLoading: root.wallpapersLoading
            wallpapersEmpty: root.wallpapersEmpty
            wallpapersError: root.wallpapersError
            automaticAccent: root.automaticAccent
            onThemePreviewRequested: (id) => root.themePreviewRequested(id)
            onAppearanceApplyRequested: root.appearanceApplyRequested()
            onAppearanceCancelRequested: root.appearanceCancelRequested()
            onWallpaperNextRequested: root.wallpaperNextRequested()
            onWallpaperReloadRequested: root.wallpaperReloadRequested()
            onWallpaperSelected: (index) => root.wallpaperSelected(index)
            onAccentToggleRequested: (enabled) => root.accentToggleRequested(enabled)
            onAccentResetRequested: root.accentResetRequested()
            onAppearanceResetRequested: root.appearanceResetRequested()
        }
    }

    Component {
        id: desktopComponent

        SettingsDesktopPage {
            stateLoaded: root.stateReady
            stateLoading: root.stateLoading
            cliAvailable: root.cliAvailable
            focusToolAvailable: root.focusToolAvailable
            actionBusy: root.actionBusy
            operationText: root.operationText
            focusMode: root.focusMode
            gamingMode: root.gamingMode
            focusPending: root.focusPending
            gamingPending: root.gamingPending
            focusFailed: root.focusFailed
            gamingFailed: root.gamingFailed
            onFocusRequested: (enabled) => root.focusRequested(enabled)
            onGamingRequested: (enabled) => root.gamingRequested(enabled)
            onReloadRequested: root.desktopReloadRequested()
        }
    }

    Component {
        id: widgetsComponent

        SettingsWidgetsPage {
            metaLoading: root.metaLoading
            metaLoaded: root.metaLoaded
            metaError: root.metaError
            components: root.components
            capabilities: root.capabilities
            activeTheme: root.activeTheme
            activePerformance: root.activePerformance
            focusMode: root.focusMode
            gamingMode: root.gamingMode
            onReloadRequested: root.metaRetryRequested()
        }
    }

    Component {
        id: launcherComponent

        SettingsLauncherPage {
            launcherLoaded: root.launcherLoaded
            launcherLoading: root.launcherLoading
            launcherError: root.launcherError
            historyEnabled: root.launcherHistoryEnabled
            pinned: root.launcherPinned
            history: root.launcherHistory
            apps: root.launcherApps
            appsLoading: root.launcherAppsLoading
            appsLoaded: root.launcherAppsLoaded
            appsError: root.launcherAppsError
            providers: root.providers
            providersLoading: root.metaLoading
            providersError: root.metaError
            launcherBusy: root.actionBusy
            operationText: root.operationText
            onReloadRequested: root.launcherReloadRequested()
            onHistoryEnabledRequested: (enabled) => root.launcherHistoryEnabledRequested(enabled)
            onClearHistoryRequested: root.launcherClearHistoryRequested()
            onPinRequested: (id, pinned) => root.launcherPinRequested(id, pinned)
        }
    }

    Component {
        id: performanceComponent

        SettingsPerformancePage {
            stateLoaded: root.stateReady
            stateLoading: root.stateLoading
            cliAvailable: root.cliAvailable
            actionBusy: root.actionBusy
            operationText: root.operationText
            activePerformance: root.activePerformance
            pendingPerformance: root.pendingPerformance
            failedPerformance: root.failedPerformance
            gamingMode: root.gamingMode
            onPerformancePreviewRequested: (id) => root.performancePreviewRequested(id)
            onPerformanceApplyRequested: root.performanceApplyRequested()
            onPerformanceCancelRequested: root.performanceCancelRequested()
        }
    }

    Component {
        id: backupComponent

        SettingsBackupPage {
            cliAvailable: root.cliAvailable
            snapshots: root.snapshots
            snapshotsLoading: root.snapshotsLoading
            snapshotsEmpty: root.snapshotsEmpty
            snapshotsError: root.snapshotsError
            actionBusy: root.actionBusy
            busyKind: root.busyKind
            operationText: root.operationText
            onSnapshotsReloadRequested: root.snapshotsReloadRequested()
            onBackupRequested: (name) => root.backupRequested(name)
            onRestoreRequested: (snapshot, confirmed) => root.restoreRequested(snapshot, confirmed)
        }
    }

    Component {
        id: aboutComponent

        SettingsAboutPage {
            emberVersion: root.emberVersion
            metaLoading: root.metaLoading
            metaError: root.metaError
            capabilities: root.capabilities
            components: root.components
            configStatus: root.configStatus
            onReloadRequested: root.aboutReloadRequested()
        }
    }
}
