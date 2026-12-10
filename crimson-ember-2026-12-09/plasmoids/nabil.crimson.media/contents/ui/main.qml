import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as Plasma5Support

PlasmoidItem {
    id: root

    property string playbackStatus: "Stopped"
    property string trackTitle: ""
    property string trackArtist: ""

    readonly property bool hasMedia: playbackStatus === "Playing" || playbackStatus === "Paused"
    readonly property string helperCmd: "/home/nabil-lunix/.local/bin/crimson-media.sh"

    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: compactRepresentation

    Plasma5Support.DataSource {
        id: mediaSource
        engine: "executable"
        connectedSources: [root.helperCmd + " status"]
        interval: 5000

        onNewData: (sourceName, data) => {
            if (data["exit code"] === 0 && data["stdout"]) {
                const parts = data["stdout"].trim().split("|")
                if (parts.length >= 3) {
                    root.playbackStatus = parts[0]
                    root.trackTitle = parts[1]
                    root.trackArtist = parts[2]
                }
            }
        }
    }

    Plasma5Support.DataSource {
        id: ctrlSource
        engine: "executable"
        onNewData: (sourceName, data) => disconnectSource(sourceName)
        function run(arg) {
            connectSource(root.helperCmd + " " + arg)
        }
    }

    compactRepresentation: Item {
        Layout.minimumWidth: pillBg.width + 6
        Layout.preferredWidth: pillBg.width + 6
        Layout.fillHeight: true

        Rectangle {
            id: pillBg
            anchors.centerIn: parent
            width: root.hasMedia ? Math.min(mediaRow.implicitWidth + 18, 240) : 32
            height: Math.min(parent.height - 6, 30)
            radius: height / 2
            color: pillHover.containsMouse ? "#45EF2929" : "#CC151419"
            border.color: root.playbackStatus === "Playing" ? "#FF651C" : "#88EF2929"
            border.width: 1

            Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 150 } }

            MouseArea {
                id: pillHover
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
            }

            // Idle minimal note icon
            Text {
                anchors.centerIn: parent
                visible: !root.hasMedia
                text: "♪"
                color: "#EF2929"
                font.pixelSize: 14
                font.bold: true
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.expanded = !root.expanded
                }
            }

            // Active media row
            RowLayout {
                id: mediaRow
                anchors.centerIn: parent
                visible: root.hasMedia
                spacing: 7

                Rectangle {
                    width: 7
                    height: 7
                    radius: 4
                    color: root.playbackStatus === "Playing" ? "#FF651C" : "#8D080D"
                }

                Text {
                    Layout.maximumWidth: 135
                    text: root.trackTitle !== "" ? root.trackTitle : "Playing"
                    elide: Text.ElideRight
                    color: "#F0EBEE"
                    font.family: "Ubuntu Sans"
                    font.pixelSize: 11
                    font.bold: true

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.expanded = !root.expanded
                    }
                }

                Text {
                    text: root.playbackStatus === "Playing" ? "❚❚" : "▶"
                    color: "#FF651C"
                    font.pixelSize: 10
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ctrlSource.run("toggle")
                    }
                }

                Text {
                    text: "⏭"
                    color: "#EF2929"
                    font.pixelSize: 11
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ctrlSource.run("next")
                    }
                }
            }
        }
    }

    fullRepresentation: Item {
        Layout.minimumWidth: 260
        Layout.minimumHeight: 145
        Layout.preferredWidth: 265
        Layout.preferredHeight: 150

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            Text {
                text: "NABIL EMBER MEDIA"
                color: "#EF2929"
                font.family: "Ubuntu Sans"
                font.pixelSize: 11
                font.bold: true
                font.letterSpacing: 1.4
            }

            Text {
                Layout.fillWidth: true
                text: root.hasMedia && root.trackTitle !== "" ? root.trackTitle : "لا يوجد تشغيل حالياً"
                elide: Text.ElideRight
                color: "#FFFFFF"
                font.family: "Ubuntu Sans"
                font.pixelSize: 14
                font.bold: true
            }

            Text {
                Layout.fillWidth: true
                text: root.trackArtist !== "" ? root.trackArtist : (root.hasMedia ? root.playbackStatus : "شغّل فيديو أو موسيقى")
                elide: Text.ElideRight
                color: "#9C959E"
                font.family: "Ubuntu Sans"
                font.pixelSize: 11
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 12

                Rectangle {
                    width: 38; height: 32; radius: 8
                    color: "#1E1C25"; border.color: "#558D080D"; border.width: 1
                    Text { anchors.centerIn: parent; text: "⏮"; color: "#F0EBEE"; font.pixelSize: 13 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ctrlSource.run("prev") }
                }

                Rectangle {
                    width: 52; height: 32; radius: 8
                    color: "#45EF2929"; border.color: "#EF2929"; border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: root.playbackStatus === "Playing" ? "❚❚" : "▶"
                        color: "#FFFFFF"; font.pixelSize: 13
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ctrlSource.run("toggle") }
                }

                Rectangle {
                    width: 38; height: 32; radius: 8
                    color: "#1E1C25"; border.color: "#558D080D"; border.width: 1
                    Text { anchors.centerIn: parent; text: "⏭"; color: "#F0EBEE"; font.pixelSize: 13 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ctrlSource.run("next") }
                }
            }
        }
    }
}
