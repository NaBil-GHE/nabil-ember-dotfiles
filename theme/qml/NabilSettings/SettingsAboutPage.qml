pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../NabilEmber"

ColumnLayout {
    id: page

    property string emberVersion: ""
    property bool metaLoading: false
    property string metaError: ""
    property var capabilities: ({})
    property var components: ({})
    property var configStatus: ({})

    signal reloadRequested()

    spacing: EmberTokens.spaceLg

    SettingsPageHeader {
        Layout.fillWidth: true
        title: "About"
        description: "Verified installation metadata and the local interfaces Ember Settings uses. Version information is read from the deployed VERSION file; no fabricated build, hardware or license data is shown."
    }

    SettingsStatusBanner {
        Layout.fillWidth: true
        visible: page.metaError !== ""
        kind: "error"
        title: "Installation metadata unavailable"
        message: page.metaError
        actionText: "Retry"
        onActionTriggered: page.reloadRequested()
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: aboutColumn.implicitHeight + EmberTokens.cardPadding * 2
        objectName: "aboutIdentityCard"

        ColumnLayout {
            id: aboutColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Ember Settings"
                caption: "Settings v2"
                titleSize: EmberTokens.typeTitle
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                Text {
                    text: "Ember version"
                    color: EmberTokens.textMuted
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeBody
                    textFormat: Text.PlainText
                }

                Item { Layout.fillWidth: true }

                Text {
                    objectName: "aboutVersionValue"
                    text: page.emberVersion !== ""
                        ? "v" + page.emberVersion
                        : (page.metaLoading ? "Loading…" : "Version unavailable")
                    color: page.emberVersion !== "" ? EmberTokens.textPrimary : EmberTokens.textMuted
                    font.family: EmberTokens.fontMono
                    font.pixelSize: EmberTokens.typeMetricCompact
                    font.weight: EmberTokens.weightMedium
                    textFormat: Text.PlainText
                    Accessible.role: Accessible.StaticText
                    Accessible.name: "Ember version " + text
                }
            }

            Text {
                Layout.fillWidth: true
                text: "Nabil Ember is a KDE Plasma 6 desktop theme, widget set and local control CLI. Ember Settings v2 is a controller plus pure presentation module built on the shared NabilEmber Liquid Glass tokens and components."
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
        Layout.preferredHeight: pathsColumn.implicitHeight + EmberTokens.cardPadding * 2
        objectName: "aboutPathsCard"

        ColumnLayout {
            id: pathsColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Local interfaces"
                caption: "Paths"
                titleSize: EmberTokens.typeTitle
            }

            Repeater {
                model: [
                    { label: "Control CLI", value: "~/.local/bin/nabil-os" },
                    { label: "Settings assets", value: "~/.local/share/nabil-ember/settings" },
                    { label: "Shared QML modules", value: "~/.local/share/nabil-ember/qml" },
                    { label: "Launcher preferences", value: "~/.config/nabil-ember-launcherrc" },
                    { label: "Session state", value: "${XDG_STATE_HOME:-~/.local/state}/nabil-ember/state.env" },
                    { label: "Snapshots", value: "${XDG_STATE_HOME:-~/.local/state}/nabil-ember/snapshots" }
                ]
                RowLayout {
                    id: pathRow
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: EmberTokens.spaceSm

                    Text {
                        text: pathRow.modelData.label
                        color: EmberTokens.textMuted
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeCaption
                        textFormat: Text.PlainText
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        Layout.maximumWidth: pathsColumn.width * 0.62
                        text: pathRow.modelData.value
                        color: EmberTokens.textSecondary
                        font.family: EmberTokens.fontMono
                        font.pixelSize: EmberTokens.typeCaption
                        elide: Text.ElideMiddle
                        horizontalAlignment: Text.AlignRight
                        textFormat: Text.PlainText
                    }
                }
            }
        }
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: behaviorColumn.implicitHeight + EmberTokens.cardPadding * 2
        objectName: "aboutBehaviorCard"

        ColumnLayout {
            id: behaviorColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "State, safety and limitations"
                caption: "Documented behavior"
                titleSize: EmberTokens.typeTitle
            }

            Text {
                Layout.fillWidth: true
                text: "Confirmed state from nabil-os ui-state is the source of truth. Appearance and performance changes stay pending until Apply, failing commands restore the last confirmed display, and every asynchronous response is matched to its request token. Mutating commands run one at a time and launcher writes use the shared launcher config with a lock and read-back verification."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            Text {
                Layout.fillWidth: true
                text: "Known boundaries: wallpapers are listed from ~/Pictures/Wallpapers (nabil-os wallpaper); widget visibility stays in Plasma; automatic wallpaper accents need Pillow; backups exclude VS Code and system settings; the app does not poll background services. Opening this app never changes the active theme, performance profile, wallpapers or snapshots by itself."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            RowLayout {
                Layout.fillWidth: true
                GlassButton {
                    objectName: "aboutReloadButton"
                    text: "Refresh installation status"
                    accessibleName: "Refresh installation and capability status"
                    compact: true
                    onClicked: page.reloadRequested()
                }
                Item { Layout.fillWidth: true }
            }
        }
    }
}
