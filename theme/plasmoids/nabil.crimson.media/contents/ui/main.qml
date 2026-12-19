import QtQuick
import org.kde.notificationmanager as Notifications
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.mpris as Mpris
import "NabilEmber"

PlasmoidItem {
    id: root
    readonly property bool quiet: Notifications.Server.inhibited

    // 100% event-driven native Plasma 6 MPRIS2 model (zero timers, zero qdbus6 polling)
    Mpris.Mpris2Model {
        id: mprisModel
    }

    readonly property var player: mprisModel.currentPlayer
    readonly property bool isPlaying: player ? player.playbackStatus === Mpris.PlaybackStatus.Playing : false
    readonly property bool hasMedia: player !== null && player.playbackStatus !== Mpris.PlaybackStatus.Stopped
    readonly property string trackTitle: player ? (player.track || "") : ""
    readonly property string trackArtist: player ? (player.artist || "") : ""
    readonly property string artUrl: player ? (player.artUrl || "") : ""

    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: compactRepresentation

    compactRepresentation: Item {
        visible: !root.quiet
        Layout.minimumWidth: root.quiet ? 0 : pillBg.width + 6
        Layout.preferredWidth: root.quiet ? 0 : pillBg.width + 6
        Layout.fillHeight: true

        GlassPill {
            id: pillBg
            anchors.centerIn: parent
            width: root.hasMedia ? Math.min(mediaRow.implicitWidth + 18, 240) : 32
            height: Math.min(parent.height - 6, 30)
            hovered: pillHover.containsMouse
            active: root.isPlaying

            Behavior on width {
                enabled: EmberTokens.animNormal > 0 && pillBg.visible
                NumberAnimation { duration: EmberTokens.animNormal; easing.type: Easing.OutCubic }
            }

            MouseArea {
                id: pillHover
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
            }

            Text {
                anchors.centerIn: parent
                visible: !root.hasMedia
                text: "♪"
                color: EmberTokens.crimson
                font.pixelSize: 14
                font.bold: true
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.expanded = !root.expanded
                }
            }

            RowLayout {
                id: mediaRow
                anchors.centerIn: parent
                visible: root.hasMedia
                spacing: 7

                Rectangle {
                    width: 7; height: 7; radius: 4
                    color: root.isPlaying ? EmberTokens.orangeGlow : EmberTokens.deepRed
                }

                Text {
                    Layout.maximumWidth: 135
                    text: root.trackTitle !== "" ? root.trackTitle : "Playing"
                    elide: Text.ElideRight
                    color: EmberTokens.textSecondary
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.textSm
                    font.bold: true

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.expanded = !root.expanded
                    }
                }

                Text {
                    text: root.isPlaying ? "❚❚" : "▶"
                    color: EmberTokens.orangeGlow
                    font.pixelSize: 10
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (root.player) root.player.PlayPause()
                    }
                }

                Text {
                    text: "⏭"
                    color: EmberTokens.crimson
                    font.pixelSize: 11
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (root.player) root.player.Next()
                    }
                }
            }
        }
    }

    fullRepresentation: GlassSurface {
        Layout.minimumWidth: 270
        Layout.minimumHeight: 155
        Layout.preferredWidth: 280
        Layout.preferredHeight: 160
        radius: EmberTokens.radiusMd

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: EmberTokens.spaceMd + 2
            spacing: EmberTokens.spaceSm + 2

            Text {
                text: "NABIL EMBER MEDIA"
                color: EmberTokens.crimson
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.textSm
                font.bold: true
                font.letterSpacing: 1.4
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm + 2

                // Cached, lazy-loaded artwork (loaded only when expanded)
                Rectangle {
                    visible: root.expanded && root.artUrl !== ""
                    width: 46; height: 46
                    radius: EmberTokens.radiusSm
                    color: EmberTokens.surfaceCard
                    border.color: EmberTokens.borderSubtle
                    clip: true

                    Image {
                        anchors.fill: parent
                        source: (root.expanded && root.artUrl !== "") ? root.artUrl : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        sourceSize.width: 46
                        sourceSize.height: 46
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        Layout.fillWidth: true
                        text: root.hasMedia && root.trackTitle !== "" ? root.trackTitle : "No active media"
                        elide: Text.ElideRight
                        color: EmberTokens.textPrimary
                        font.family: EmberTokens.fontUi
                        font.pixelSize: 14
                        font.bold: true
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.trackArtist !== "" ? root.trackArtist : (root.isPlaying ? "Playing" : "Idle")
                        elide: Text.ElideRight
                        color: EmberTokens.textMuted
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.textSm
                    }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: EmberTokens.spaceSm + 2

                GlassButton {
                    text: "⏮"
                    compact: true
                    onClicked: if (root.player) root.player.Previous()
                }
                GlassButton {
                    text: root.isPlaying ? "❚❚" : "▶"
                    active: true
                    compact: true
                    onClicked: if (root.player) root.player.PlayPause()
                }
                GlassButton {
                    text: "⏭"
                    compact: true
                    onClicked: if (root.player) root.player.Next()
                }
            }
        }
    }
}
