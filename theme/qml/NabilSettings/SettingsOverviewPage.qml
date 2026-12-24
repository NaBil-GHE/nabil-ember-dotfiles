pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../NabilEmber"

ColumnLayout {
    id: page

    property string emberVersion: ""
    property string activeTheme: ""
    property string activePerformance: ""
    property bool focusMode: false
    property bool gamingMode: false
    property bool automaticAccent: false
    property string wallpaperName: ""
    property bool stateLoaded: false
    property bool stateLoading: false
    property bool metaLoading: false
    property string metaError: ""
    property var capabilities: ({})
    property var components: ({})
    property var configStatus: ({})
    property int wallpapersCount: 0
    property bool wallpapersLoading: false
    property int snapshotsCount: 0
    property bool snapshotsLoading: false
    property int launcherHistoryCount: 0
    property bool launcherLoaded: false

    signal navigateRequested(string id)
    signal reloadRequested()

    spacing: EmberTokens.spaceLg

    function themeLabel(id) {
        switch (id) {
        case "ember": return "Ember"
        case "nordic": return "Nordic"
        case "minimal": return "Minimal"
        case "ice": return "Obsidian Ice"
        default: return ""
        }
    }

    function perfLabel(id) {
        switch (id) {
        case "balanced": return "Balanced"
        case "low": return "Low Resource"
        default: return ""
        }
    }

    function availability(value, loading) {
        if (loading) return "Checking…"
        return value === true ? "Available" : "Unavailable"
    }

    function countLabel(value, loading) {
        if (loading) return "Checking…"
        return value < 0 ? "Unavailable" : String(value)
    }

    function statusValue(value, loading, availableText, unavailableText) {
        if (loading) return "Loading…"
        return value ? availableText : unavailableText
    }

    readonly property var capabilityRows: [
        { key: "cli", label: "nabil-os CLI" },
        { key: "qml", label: "QML runtime" },
        { key: "python", label: "Python 3" },
        { key: "accent", label: "Accent helper (accent.py)" },
        { key: "launcherApps", label: "Launcher app catalog" },
        { key: "focusTool", label: "Focus mode tooling" },
        { key: "kreadconfig", label: "kreadconfig6 / kwriteconfig6" },
        { key: "systemSettings", label: "KDE System Settings" }
    ]

    readonly property var componentRows: [
        { key: "hud", label: "Sweet Neon HUD" },
        { key: "clock", label: "Sweet Neon Clock" },
        { key: "media", label: "Crimson Media Pill" },
        { key: "controlCenter", label: "Ember Control Center" },
        { key: "launcher", label: "Ember Smart Launcher" }
    ]

    SettingsPageHeader {
        Layout.fillWidth: true
        title: "Overview"
        description: "Confirmed Ember state, installed components and available capabilities read from the local installation. No simulated hardware or health metrics are shown."
    }

    SettingsStatusBanner {
        Layout.fillWidth: true
        visible: page.metaError !== ""
        kind: "error"
        title: "Capability information unavailable"
        message: page.metaError
        actionText: "Retry"
        onActionTriggered: page.reloadRequested()
    }

    GridLayout {
        Layout.fillWidth: true
        columns: page.width < 620 ? 1 : 2
        columnSpacing: EmberTokens.spaceMd
        rowSpacing: EmberTokens.spaceMd

        GlassCard {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            Layout.preferredHeight: activeCard.implicitHeight + EmberTokens.cardPadding * 2
            objectName: "overviewActiveCard"

            ColumnLayout {
                id: activeCard
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: EmberTokens.cardPadding
                spacing: EmberTokens.spaceSm

                GlassSectionHeader {
                    Layout.fillWidth: true
                    text: "Active configuration"
                    caption: page.stateLoading && !page.stateLoaded ? "Loading" : "Confirmed"
                    titleSize: EmberTokens.typeTitle
                }

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Ember Settings"
                        color: EmberTokens.textMuted
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeBody
                        textFormat: Text.PlainText
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: page.emberVersion !== "" ? "v" + page.emberVersion : (page.metaLoading ? "Loading…" : "Version unavailable")
                        color: page.emberVersion !== "" ? EmberTokens.textPrimary : EmberTokens.textMuted
                        font.family: EmberTokens.fontMono
                        font.pixelSize: EmberTokens.typeMetricCompact
                        textFormat: Text.PlainText
                        Accessible.name: "Ember Settings version " + text
                    }
                }

                GlassDivider { Layout.fillWidth: true }

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Active theme"
                        color: EmberTokens.textMuted
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeBody
                        textFormat: Text.PlainText
                    }
                    Item { Layout.fillWidth: true }
                    GlassStatusIndicator {
                        status: page.activeTheme !== "" ? "accent" : "neutral"
                        text: page.stateLoading && !page.stateLoaded
                            ? "Loading…"
                            : (page.activeTheme !== "" ? page.themeLabel(page.activeTheme) : "Unavailable")
                        accessibleName: "Active theme " + text
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Performance profile"
                        color: EmberTokens.textMuted
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeBody
                        textFormat: Text.PlainText
                    }
                    Item { Layout.fillWidth: true }
                    GlassStatusIndicator {
                        status: page.activePerformance === "low"
                            ? "warn"
                            : (page.activePerformance !== "" ? "ok" : "neutral")
                        text: page.stateLoading && !page.stateLoaded
                            ? "Loading…"
                            : (page.activePerformance !== ""
                                ? page.perfLabel(page.activePerformance)
                                : "Unavailable")
                        accessibleName: "Active performance profile " + text
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Wallpaper"
                        color: EmberTokens.textMuted
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeBody
                        textFormat: Text.PlainText
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        Layout.maximumWidth: page.width * 0.55
                        text: page.wallpaperName !== ""
                            ? page.wallpaperName
                            : (page.stateLoaded ? "Not set" : "Unavailable")
                        color: EmberTokens.textSecondary
                        font.family: EmberTokens.fontMono
                        font.pixelSize: EmberTokens.typeMetricCompact
                        elide: Text.ElideMiddle
                        textFormat: Text.PlainText
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Accent"
                        color: EmberTokens.textMuted
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeBody
                        textFormat: Text.PlainText
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: page.stateLoaded
                            ? (page.automaticAccent ? "Match wallpaper" : "Theme default")
                            : "Unavailable"
                        color: EmberTokens.textSecondary
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeBody
                        textFormat: Text.PlainText
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: EmberTokens.spaceSm
                    GlassStatusIndicator {
                        status: page.focusMode ? "info" : "neutral"
                        text: page.focusMode ? "Focus on" : "Focus off"
                        accessibleName: "Focus mode " + (page.focusMode ? "on" : "off")
                    }
                    GlassStatusIndicator {
                        status: page.gamingMode ? "warn" : "neutral"
                        text: page.gamingMode ? "Gaming on" : "Gaming off"
                        accessibleName: "Gaming mode " + (page.gamingMode ? "on" : "off")
                    }
                }
            }
        }

        GlassCard {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            Layout.preferredHeight: componentsCard.implicitHeight + EmberTokens.cardPadding * 2
            objectName: "overviewComponentsCard"

            ColumnLayout {
                id: componentsCard
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: EmberTokens.cardPadding
                spacing: EmberTokens.spaceSm

                GlassSectionHeader {
                    Layout.fillWidth: true
                    text: "Installed components"
                    caption: "Local plasmoids"
                    titleSize: EmberTokens.typeTitle
                }

                Repeater {
                    model: page.componentRows
                    RowLayout {
                        id: componentRow
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: EmberTokens.spaceSm
                        GlassStatusIndicator {
                            status: page.components && page.components[componentRow.modelData.key] ? "ok" : "neutral"
                            text: componentRow.modelData.label
                            accessibleName: componentRow.modelData.label + " " + (page.metaLoading
                                ? "checking"
                                : (page.components && page.components[componentRow.modelData.key] ? "installed" : "not installed"))
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: page.metaLoading
                                ? "Checking…"
                                : (page.components && page.components[componentRow.modelData.key] ? "Installed" : "Not installed")
                            color: page.components && page.components[componentRow.modelData.key]
                                ? EmberTokens.statusOk
                                : EmberTokens.textMuted
                            font.family: EmberTokens.fontMono
                            font.pixelSize: EmberTokens.typeCaption
                            textFormat: Text.PlainText
                        }
                    }
                }
            }
        }

        GlassCard {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            Layout.preferredHeight: capsCard.implicitHeight + EmberTokens.cardPadding * 2
            objectName: "overviewCapabilitiesCard"

            ColumnLayout {
                id: capsCard
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: EmberTokens.cardPadding
                spacing: EmberTokens.spaceSm

                GlassSectionHeader {
                    Layout.fillWidth: true
                    text: "Available capabilities"
                    caption: "Read-only probes"
                    titleSize: EmberTokens.typeTitle
                }

                Repeater {
                    model: page.capabilityRows
                    RowLayout {
                        id: capabilityRow
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: EmberTokens.spaceSm
                        GlassStatusIndicator {
                            status: page.capabilities && page.capabilities[capabilityRow.modelData.key] ? "ok" : "neutral"
                            text: capabilityRow.modelData.label
                            accessibleName: capabilityRow.modelData.label + " " + page.availability(
                                page.capabilities ? page.capabilities[capabilityRow.modelData.key] : false, page.metaLoading)
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: page.availability(
                                page.capabilities ? page.capabilities[capabilityRow.modelData.key] : false, page.metaLoading)
                            color: page.capabilities && page.capabilities[capabilityRow.modelData.key]
                                ? EmberTokens.statusOk
                                : (page.metaLoading ? EmberTokens.textMuted : EmberTokens.statusWarn)
                            font.family: EmberTokens.fontMono
                            font.pixelSize: EmberTokens.typeCaption
                            textFormat: Text.PlainText
                        }
                    }
                }
            }
        }

        GlassCard {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            Layout.preferredHeight: configCard.implicitHeight + EmberTokens.cardPadding * 2
            objectName: "overviewConfigCard"

            ColumnLayout {
                id: configCard
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: EmberTokens.cardPadding
                spacing: EmberTokens.spaceSm

                GlassSectionHeader {
                    Layout.fillWidth: true
                    text: "Configuration status"
                    caption: "Local files"
                    titleSize: EmberTokens.typeTitle
                }

                Repeater {
                    model: [
                        { label: "State file", value: page.stateLoaded ? "Active" : (page.stateLoading ? "Loading…" : "Unavailable") },
                        { label: "State directory", value: page.metaLoading ? "Checking…" : (page.configStatus && page.configStatus.stateDir ? "Present" : "Not created") },
                        { label: "Launcher config", value: page.metaLoading ? "Checking…" : (page.configStatus && page.configStatus.launcherConfig ? "Saved" : "Using defaults") },
                        { label: "Wallpapers", value: page.countLabel(page.wallpapersCount, page.wallpapersLoading) },
                        { label: "Backups", value: page.countLabel(page.snapshotsCount, page.snapshotsLoading) },
                        { label: "Launcher history", value: page.launcherLoaded ? String(page.launcherHistoryCount) + " entries" : "Unavailable" }
                    ]
                    RowLayout {
                        id: configRow
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: EmberTokens.spaceSm
                        Text {
                            text: configRow.modelData.label
                            color: EmberTokens.textMuted
                            font.family: EmberTokens.fontUi
                            font.pixelSize: EmberTokens.typeBody
                            textFormat: Text.PlainText
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: configRow.modelData.value
                            color: EmberTokens.textSecondary
                            font.family: EmberTokens.fontMono
                            font.pixelSize: EmberTokens.typeMetricCompact
                            textFormat: Text.PlainText
                        }
                    }
                }
            }
        }
    }
}
