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
    readonly property bool hasMedia: !!player && player.playbackStatus !== Mpris.PlaybackStatus.Stopped
    readonly property bool canControl: !!player && player.canControl !== false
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

            EmberCompactButton {
                anchors.centerIn: parent
                visible: !root.hasMedia
                text: "♪"
                accessibleName: "Open media controls"
                textColor: EmberTokens.crimson
                pixelSize: 14
                bold: true
                horizontalPadding: 4
                minWidth: 24
                minHeight: 22
                onClicked: root.expanded = !root.expanded
            }

            RowLayout {
                id: mediaRow
                anchors.centerIn: parent
                visible: root.hasMedia
                spacing: 7

                GlassStatusIndicator {
                    status: root.isPlaying ? "highlight" : "deep"
                    showDot: true
                    dotSize: EmberTokens.statusDotSize
                }

                EmberCompactButton {
                    Layout.maximumWidth: 135
                    text: root.trackTitle !== "" ? root.trackTitle : "Playing"
                    accessibleName: "Open media controls"
                    textColor: EmberTokens.textSecondary
                    pixelSize: EmberTokens.textSm
                    bold: true
                    horizontalPadding: 2
                    minWidth: 0
                    onClicked: root.expanded = !root.expanded
                }

                EmberCompactButton {
                    text: root.isPlaying ? "❚❚" : "▶"
                    accessibleName: root.isPlaying ? "Pause" : "Play"
                    enabled: root.canControl
                    active: root.isPlaying
                    textColor: EmberTokens.orangeGlow
                    pixelSize: 10
                    horizontalPadding: 2
                    minWidth: 18
                    minHeight: 18
                    onClicked: if (root.canControl) root.player.PlayPause()
                }

                EmberCompactButton {
                    text: "⏭"
                    accessibleName: "Next"
                    enabled: root.canControl
                    textColor: EmberTokens.crimson
                    pixelSize: 11
                    horizontalPadding: 2
                    minWidth: 18
                    minHeight: 18
                    onClicked: if (root.canControl) root.player.Next()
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

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Nabil Ember Media"
                uppercase: true
                accent: true
                titleSize: EmberTokens.textSm
                tracking: EmberTokens.trackingWide
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm + 2

                // Cached, lazy-loaded artwork (loaded only when expanded)
                GlassCard {
                    visible: root.expanded && root.artUrl !== ""
                    width: 46; height: 46
                    radius: EmberTokens.radiusSm
                    level: 3
                    showSpecular: false
                    rimColor: EmberTokens.borderSubtle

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
                        font.pixelSize: EmberTokens.typeTitle
                        font.weight: EmberTokens.weightDemiBold
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.trackArtist !== "" ? root.trackArtist : (root.isPlaying ? "Playing" : "Idle")
                        elide: Text.ElideRight
                        color: EmberTokens.textMuted
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.textSm
                        font.weight: EmberTokens.weightRegular
                    }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: EmberTokens.spaceSm + 2

                GlassIconButton {
                    icon: "⏮"
                    accessibleName: "Previous"
                    enabled: root.canControl
                    iconSize: EmberTokens.textSm
                    onClicked: if (root.canControl) root.player.Previous()
                }
                GlassIconButton {
                    icon: root.isPlaying ? "❚❚" : "▶"
                    active: root.isPlaying
                    accessibleName: root.isPlaying ? "Pause" : "Play"
                    enabled: root.canControl
                    iconSize: EmberTokens.textSm
                    onClicked: if (root.canControl) root.player.PlayPause()
                }
                GlassIconButton {
                    icon: "⏭"
                    accessibleName: "Next"
                    enabled: root.canControl
                    iconSize: EmberTokens.textSm
                    onClicked: if (root.canControl) root.player.Next()
                }
            }
        }
    }
}
