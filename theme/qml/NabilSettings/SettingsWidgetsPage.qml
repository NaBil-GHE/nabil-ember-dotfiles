pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../NabilEmber"

ColumnLayout {
    id: page

    property bool metaLoading: false
    property bool metaLoaded: false
    property string metaError: ""
    property var components: ({})
    property var capabilities: ({})
    property string activeTheme: ""
    property string activePerformance: ""
    property bool focusMode: false
    property bool gamingMode: false

    signal reloadRequested()

    spacing: EmberTokens.spaceLg

    function profileSummary() {
        if (page.activePerformance === "low")
            return "Low Resource is active: nabil-os sets KDE AnimationDurationFactor to 0 and disables KWin effects. Shared Ember controls derive lowResource from that setting, and components that read ui-state (Control Center, HUD, Settings) also map it to EmberTokens.resourceMode."
        if (page.activePerformance === "balanced")
            return "Balanced is active: KDE AnimationDurationFactor is 0.75 with blur and the listed KWin effects enabled. Shared Ember controls keep short transitions and the HUD refreshes sensors at 2500 ms while visible."
        return "The active performance profile is unavailable; widget motion follows the last confirmed EmberTokens.lowResource state."
    }

    readonly property var componentRows: [
        {
            key: "hud",
            label: "Sweet Neon HUD",
            detail: "Native KSysGuard CPU, RAM, temperature and network readouts. Sensors pause while hidden or while notifications are inhibited. Refresh interval follows Low Resource mode (5000 ms instead of 2500 ms)."
        },
        {
            key: "clock",
            label: "Sweet Neon Clock",
            detail: "Minute-aligned desktop clock. Hidden while notifications are inhibited (Focus Mode). No background polling beyond the minute timer while visible."
        },
        {
            key: "media",
            label: "Crimson Media Pill",
            detail: "Event-driven MPRIS2 media pill with keyboard-accessible transport controls. Hidden while notifications are inhibited. No timers or qdbus polling."
        },
        {
            key: "controlCenter",
            label: "Ember Control Center",
            detail: "Quick settings for Wi-Fi, Bluetooth, Focus/Gaming, audio, brightness, media, theme cards and performance profiles. Its hardware controls stay in the Control Center and are not duplicated here."
        },
        {
            key: "launcher",
            label: "Ember Smart Launcher",
            detail: "Keyboard-first app search with native KDE file/settings providers, pinned apps and optional launch history. Manage its local preferences on the Launcher page."
        }
    ]

    SettingsPageHeader {
        Layout.fillWidth: true
        title: "Widgets"
        description: "Installed Ember Plasmoids and the shared behavior they expose. These widgets do not define per-widget preference schemas, so Settings shows verified status and behavior instead of no-op switches."
    }

    SettingsStatusBanner {
        Layout.fillWidth: true
        visible: page.metaError !== ""
        kind: "error"
        title: "Widget status unavailable"
        message: page.metaError
        actionText: "Retry"
        onActionTriggered: page.reloadRequested()
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: currentColumn.implicitHeight + EmberTokens.cardPadding * 2
        objectName: "widgetsSharedBehaviorCard"

        ColumnLayout {
            id: currentColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Shared widget behavior"
                caption: "From confirmed state"
                titleSize: EmberTokens.typeTitle
            }

            Flow {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                GlassStatusIndicator {
                    status: page.activeTheme !== "" ? "accent" : "neutral"
                    text: "Theme: " + (page.activeTheme !== "" ? page.activeTheme : "Unavailable")
                }
                GlassStatusIndicator {
                    status: page.activePerformance === "low" ? "warn" : (page.activePerformance !== "" ? "ok" : "neutral")
                    text: "Performance: " + (page.activePerformance !== "" ? page.activePerformance : "Unavailable")
                }
                GlassStatusIndicator {
                    status: page.focusMode ? "info" : "neutral"
                    text: "Focus: " + (page.focusMode ? "on" : "off")
                }
                GlassStatusIndicator {
                    status: page.gamingMode ? "warn" : "neutral"
                    text: "Gaming: " + (page.gamingMode ? "on" : "off")
                }
            }

            Text {
                Layout.fillWidth: true
                text: page.profileSummary()
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }
        }
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: listColumn.implicitHeight + EmberTokens.cardPadding * 2
        objectName: "widgetsComponentsCard"

        ColumnLayout {
            id: listColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceMd

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Installed Ember Plasmoids"
                caption: page.metaLoading ? "Checking" : (page.metaLoaded ? "Local installation" : "Unavailable")
                titleSize: EmberTokens.typeTitle
            }

            Repeater {
                model: page.componentRows
                ColumnLayout {
                    id: widgetRow
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 3

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: EmberTokens.spaceSm

                        GlassStatusIndicator {
                            status: page.components && page.components[widgetRow.modelData.key] ? "ok" : "neutral"
                            text: widgetRow.modelData.label
                            accessibleName: widgetRow.modelData.label + " "
                                + (page.metaLoading ? "checking" : (page.components && page.components[widgetRow.modelData.key] ? "installed" : "not installed"))
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: page.metaLoading
                                ? "Checking…"
                                : (page.components && page.components[widgetRow.modelData.key] ? "Installed" : "Not installed")
                            color: page.components && page.components[widgetRow.modelData.key]
                                ? EmberTokens.statusOk
                                : EmberTokens.textMuted
                            font.family: EmberTokens.fontMono
                            font.pixelSize: EmberTokens.typeCaption
                            textFormat: Text.PlainText
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: widgetRow.modelData.detail
                        color: EmberTokens.textMuted
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeCaption
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                    }
                }
            }

            GlassDivider { Layout.fillWidth: true }

            Text {
                Layout.fillWidth: true
                text: "Widget visibility, panel placement and sizing are managed by Plasma's widget editing controls. System hardware quick controls stay in the Ember Control Center so there is one owner for each setting."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            RowLayout {
                Layout.fillWidth: true
                GlassButton {
                    objectName: "widgetsReloadButton"
                    text: "Refresh component status"
                    accessibleName: "Refresh installed widget component status"
                    compact: true
                    onClicked: page.reloadRequested()
                }
                Item { Layout.fillWidth: true }
            }
        }
    }
}
