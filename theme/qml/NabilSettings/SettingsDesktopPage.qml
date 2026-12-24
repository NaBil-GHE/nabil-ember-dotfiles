import QtQuick
import QtQuick.Layouts
import "../NabilEmber"

ColumnLayout {
    id: page

    property bool stateLoaded: false
    property bool stateLoading: false
    property bool cliAvailable: true
    property bool focusToolAvailable: true
    property bool actionBusy: false
    property string operationText: ""
    property bool focusMode: false
    property bool gamingMode: false
    property bool focusPending: false
    property bool gamingPending: false
    property bool focusFailed: false
    property bool gamingFailed: false

    signal focusRequested(bool enabled)
    signal gamingRequested(bool enabled)
    signal reloadRequested()

    spacing: EmberTokens.spaceLg

    SettingsPageHeader {
        Layout.fillWidth: true
        title: "Desktop"
        description: "Session modes implemented by nabil-os. Both controls are confirmed from nabil-os ui-state and keep the last confirmed value when a command cannot be verified."
    }

    SettingsStatusBanner {
        Layout.fillWidth: true
        visible: page.stateLoading && !page.stateLoaded
        kind: "info"
        title: "Loading confirmed session state"
        message: "Reading nabil-os ui-state…"
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: focusColumn.implicitHeight + EmberTokens.cardPadding * 2
        objectName: "desktopFocusCard"

        ColumnLayout {
            id: focusColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Focus Mode"
                caption: page.stateLoaded
                    ? (page.focusMode ? "Confirmed: on" : "Confirmed: off")
                    : (page.stateLoading ? "Loading" : "Unavailable")
                titleSize: EmberTokens.typeTitle
            }

            Text {
                Layout.fillWidth: true
                text: "Suppresses desktop notifications from the session through kde-inhibit and systemd-run. Turning it off stops the inhibition service. The confirmed state comes from the focus service marker in nabil-os ui-state."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                GlassStatusIndicator {
                    status: page.focusMode ? "info" : "neutral"
                    text: page.focusMode ? "Focus on" : "Focus off"
                    accessibleName: "Focus mode " + (page.focusMode ? "on" : "off")
                }

                Item { Layout.fillWidth: true }

                GlassToggle {
                    objectName: "focusToggle"
                    text: page.focusPending ? "Applying Focus Mode…" : "Enable Focus Mode"
                    checked: page.focusMode
                    enabled: page.stateLoaded && page.cliAvailable && page.focusToolAvailable && !page.actionBusy
                    onToggled: (value) => page.focusRequested(value)
                }
            }

            Text {
                Layout.fillWidth: true
                visible: !page.focusToolAvailable
                text: "Focus Mode tooling is unavailable (systemctl, systemd-run or kde-inhibit is missing)."
                color: EmberTokens.statusWarn
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            Text {
                Layout.fillWidth: true
                visible: page.focusFailed
                text: "Focus Mode could not be confirmed. Showing the last confirmed state."
                color: EmberTokens.statusDanger
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }

            Text {
                Layout.fillWidth: true
                visible: page.focusPending && page.operationText !== ""
                text: page.operationText
                color: EmberTokens.statusInfo
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }
        }
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: gamingColumn.implicitHeight + EmberTokens.cardPadding * 2
        objectName: "desktopGamingCard"

        ColumnLayout {
            id: gamingColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Gaming Mode"
                caption: page.stateLoaded
                    ? (page.gamingMode ? "Confirmed: on" : "Confirmed: off")
                    : (page.stateLoading ? "Loading" : "Unavailable")
                titleSize: EmberTokens.typeTitle
            }

            Text {
                Layout.fillWidth: true
                text: "Saves the current performance profile, then applies the Low Resource profile. Turning Gaming Mode off restores the saved profile. If the Low Resource switch fails, the saved marker is removed and the confirmed state is re-read."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                GlassStatusIndicator {
                    status: page.gamingMode ? "warn" : "neutral"
                    text: page.gamingMode ? "Gaming on" : "Gaming off"
                    accessibleName: "Gaming mode " + (page.gamingMode ? "on" : "off")
                }

                Item { Layout.fillWidth: true }

                GlassToggle {
                    objectName: "gamingToggle"
                    text: page.gamingPending ? "Applying Gaming Mode…" : "Enable Gaming Mode"
                    checked: page.gamingMode
                    enabled: page.stateLoaded && page.cliAvailable && !page.actionBusy
                    onToggled: (value) => page.gamingRequested(value)
                }
            }

            Text {
                Layout.fillWidth: true
                visible: page.gamingFailed
                text: "Gaming Mode could not be confirmed. Showing the last confirmed state."
                color: EmberTokens.statusDanger
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }

            Text {
                Layout.fillWidth: true
                visible: page.gamingPending && page.operationText !== ""
                text: page.operationText
                color: EmberTokens.statusInfo
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }
        }
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: notesColumn.implicitHeight + EmberTokens.cardPadding * 2

        ColumnLayout {
            id: notesColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Session notes"
                caption: "Read-only"
                titleSize: EmberTokens.typeTitle
            }

            Text {
                Layout.fillWidth: true
                text: "Focus and Gaming are manual session modes. Do Not Disturb also hides the custom Clock, Media and HUD readouts. Nothing in this page changes panel layout, Plasma widget settings or hardware controls."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            RowLayout {
                Layout.fillWidth: true
                GlassButton {
                    objectName: "desktopReloadButton"
                    text: "Refresh confirmed state"
                    accessibleName: "Refresh confirmed desktop session state"
                    compact: true
                    enabled: !page.actionBusy
                    onClicked: page.reloadRequested()
                }
                Item { Layout.fillWidth: true }
            }
        }
    }
}
