pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../NabilEmber"

ColumnLayout {
    id: page

    property bool stateLoaded: false
    property bool stateLoading: false
    property bool cliAvailable: true
    property bool actionBusy: false
    property string operationText: ""
    property string activePerformance: ""
    property string pendingPerformance: ""
    property string failedPerformance: ""
    property bool gamingMode: false
    property bool previewMode: false

    signal performancePreviewRequested(string id)
    signal performanceApplyRequested()
    signal performanceCancelRequested()

    spacing: EmberTokens.spaceLg

    readonly property var profiles: [
        {
            id: "balanced",
            label: "Balanced",
            summary: "Default visual polish with animations and KWin effects enabled through nabil-os perf balanced.",
            details: [
                "KDE AnimationDurationFactor 0.75",
                "Blur enabled at strength 6 with noise strength 0",
                "Scale, Slide and Magic Lamp enabled; Translucency disabled",
                "HUD sensor refresh 2500 ms while visible"
            ]
        },
        {
            id: "low",
            label: "Low Resource",
            summary: "Reduces visual effects through nabil-os perf low and switches Ember components into low-resource presentation.",
            details: [
                "KDE AnimationDurationFactor 0 (animations disabled)",
                "Blur, Scale, Slide, Magic Lamp and Translucency disabled in KWin",
                "Shared Ember controls disable nonessential motion and specular sheen when lowResource is active",
                "HUD sensor refresh 5000 ms while visible after it reads ui-state"
            ]
        }
    ]

    function profileLabel(id) {
        return id === "low" ? "Low Resource" : (id === "balanced" ? "Balanced" : "")
    }

    SettingsPageHeader {
        Layout.fillWidth: true
        title: "Performance"
        description: "Switch between the two performance profiles implemented by nabil-os. Select a profile, then Apply. Only behavior present in the CLI and shared Ember tokens is described; no CPU, memory or frame-rate claims are shown."
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: profileColumn.implicitHeight + EmberTokens.cardPadding * 2
        objectName: "performanceProfilesCard"

        ColumnLayout {
            id: profileColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceMd

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Performance profile"
                caption: page.stateLoaded
                    ? "Active: " + page.profileLabel(page.activePerformance)
                    : (page.stateLoading ? "Loading" : "Unavailable")
                titleSize: EmberTokens.typeTitle
            }

            GridLayout {
                Layout.fillWidth: true
                columns: page.width < 620 ? 1 : 2
                columnSpacing: EmberTokens.spaceMd
                rowSpacing: EmberTokens.spaceMd

                Repeater {
                    model: page.profiles
                    SettingsPerformanceCard {
                        required property var modelData
                        objectName: "performanceCard_" + modelData.id
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        label: modelData.label
                        summary: modelData.summary
                        details: modelData.details
                        selected: page.activePerformance === modelData.id
                        pending: page.pendingPerformance === modelData.id
                        failed: page.failedPerformance === modelData.id
                        enabled: page.stateLoaded && page.cliAvailable && !page.actionBusy
                        onClicked: page.performancePreviewRequested(modelData.id)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                Text {
                    Layout.fillWidth: true
                    text: page.pendingPerformance !== ""
                        ? "Pending: " + page.profileLabel(page.pendingPerformance) + ". Apply to confirm the change."
                        : (page.failedPerformance !== ""
                            ? "Could not apply " + page.profileLabel(page.failedPerformance) + ". Active profile remains "
                                + (page.profileLabel(page.activePerformance) || "unavailable") + "."
                            : "No unapplied performance changes.")
                    color: page.failedPerformance !== ""
                        ? EmberTokens.statusDanger
                        : (page.pendingPerformance !== "" ? EmberTokens.statusWarn : EmberTokens.textMuted)
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeCaption
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                }

                GlassButton {
                    objectName: "performanceCancelButton"
                    text: "Cancel"
                    accessibleName: "Cancel pending performance profile change"
                    compact: true
                    enabled: page.stateLoaded && !page.actionBusy
                        && (page.pendingPerformance !== "" || page.failedPerformance !== "")
                    onClicked: page.performanceCancelRequested()
                }

                GlassButton {
                    objectName: "performanceApplyButton"
                    text: "Apply profile"
                    accessibleName: "Apply selected performance profile"
                    active: page.pendingPerformance !== ""
                    enabled: page.stateLoaded && page.cliAvailable && !page.actionBusy
                        && page.pendingPerformance !== ""
                    onClicked: page.performanceApplyRequested()
                }
            }

            Text {
                Layout.fillWidth: true
                visible: page.actionBusy && page.operationText !== ""
                text: page.operationText
                color: EmberTokens.statusInfo
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            SettingsStatusBanner {
                Layout.fillWidth: true
                visible: page.gamingMode
                kind: "warning"
                title: "Gaming Mode currently holds the performance profile"
                message: "Gaming Mode applies Low Resource and restores the saved profile when turned off. Changing performance here is still confirmed from nabil-os ui-state."
            }
        }
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: propagationColumn.implicitHeight + EmberTokens.cardPadding * 2

        ColumnLayout {
            id: propagationColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Propagation to Ember components"
                caption: "Applied live"
                titleSize: EmberTokens.typeTitle
            }

            Text {
                Layout.fillWidth: true
                text: "nabil-os perf writes KDE AnimationDurationFactor and KWin effects, saves the confirmed profile to state.env, then requests a KWin reconfigure (best effort). Shared Ember controls read EmberTokens.lowResource, which is true when KDE AnimationDurationFactor is 0 or when resourceMode is set to low from nabil-os ui-state. Control Center binds resourceMode from its ui-state read, the HUD maps ui-state when it refreshes on expansion and slows sensors to 5000 ms, and Settings maps the confirmed state to its own UI."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }
        }
    }
}
