import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    property string hoursText: "00"
    property string minutesText: "00"
    property string secondsText: "00"
    property string dateText: ""
    property bool colonVisible: true

    function updateClock() {
        const now = new Date()
        root.hoursText = Qt.formatTime(now, "hh")
        root.minutesText = Qt.formatTime(now, "mm")
        root.secondsText = Qt.formatTime(now, "ss")
        root.dateText = Qt.formatDate(now, "dddd  •  dd MMM yyyy").toUpperCase()
        root.colonVisible = !root.colonVisible
    }

    Component.onCompleted: updateClock()

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.updateClock()
    }

    fullRepresentation: Item {
        Layout.minimumWidth: 320
        Layout.minimumHeight: 130
        Layout.preferredWidth: 380
        Layout.preferredHeight: 150

        Rectangle {
            anchors.centerIn: parent
            width: contentCol.implicitWidth + 44
            height: contentCol.implicitHeight + 30
            radius: 18
            color: "#66161925"
            border.color: "#55C50ED2"
            border.width: 1

            ColumnLayout {
                id: contentCol
                anchors.centerIn: parent
                spacing: 8

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 4

                    Text {
                        text: root.hoursText
                        color: "#FEFEFE"
                        font.family: "Ubuntu Sans"
                        font.pixelSize: 64
                        font.weight: Font.Bold
                    }

                    Text {
                        text: ":"
                        color: "#E65CF0"
                        opacity: root.colonVisible ? 1.0 : 0.35
                        font.family: "Ubuntu Sans"
                        font.pixelSize: 58
                        font.weight: Font.Bold
                        Behavior on opacity { NumberAnimation { duration: 250 } }
                    }

                    Text {
                        text: root.minutesText
                        color: "#00C1E4"
                        font.family: "Ubuntu Sans"
                        font.pixelSize: 64
                        font.weight: Font.Light
                    }

                    Text {
                        text: root.secondsText
                        color: "#B3D3DAE3"
                        font.family: "Hack"
                        font.pixelSize: 18
                        Layout.alignment: Qt.AlignBottom
                        Layout.bottomMargin: 12
                        Layout.leftMargin: 4
                    }
                }

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 220
                    height: 2
                    radius: 1
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "#00C50ED2" }
                        GradientStop { position: 0.3; color: "#C50ED2" }
                        GradientStop { position: 0.7; color: "#00C1E4" }
                        GradientStop { position: 1.0; color: "#0000C1E4" }
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.dateText
                    color: "#D3DAE3"
                    font.family: "Ubuntu Sans"
                    font.pixelSize: 13
                    font.letterSpacing: 2.2
                }
            }
        }
    }
}
