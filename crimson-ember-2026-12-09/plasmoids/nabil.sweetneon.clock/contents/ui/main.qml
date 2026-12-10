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
    property string dateText: ""
    property string greetingText: "WELCOME, NABIL"

    function updateClock() {
        const now = new Date()
        const h = now.getHours()
        root.hoursText = Qt.formatTime(now, "hh")
        root.minutesText = Qt.formatTime(now, "mm")
        root.dateText = Qt.formatDate(now, "dddd  •  dd MMM yyyy").toUpperCase()

        if (h >= 5 && h < 12) {
            root.greetingText = "GOOD MORNING, NABIL"
        } else if (h >= 12 && h < 18) {
            root.greetingText = "GOOD AFTERNOON, NABIL"
        } else if (h >= 18 && h < 23) {
            root.greetingText = "GOOD EVENING, NABIL"
        } else {
            root.greetingText = "LATE NIGHT, NABIL"
        }
    }

    Component.onCompleted: updateClock()

    Timer {
        interval: 15000
        running: true
        repeat: true
        onTriggered: root.updateClock()
    }

    fullRepresentation: Item {
        Layout.minimumWidth: 320
        Layout.minimumHeight: 155
        Layout.preferredWidth: 380
        Layout.preferredHeight: 170

        Rectangle {
            anchors.centerIn: parent
            width: contentCol.implicitWidth + 48
            height: contentCol.implicitHeight + 30
            radius: 20
            color: "#85151419"
            border.color: "#77EF2929"
            border.width: 1

            ColumnLayout {
                id: contentCol
                anchors.centerIn: parent
                spacing: 7

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.greetingText
                    color: "#FF651C"
                    font.family: "Ubuntu Sans"
                    font.pixelSize: 11
                    font.bold: true
                    font.letterSpacing: 3.0
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 4

                    Text {
                        text: root.hoursText
                        color: "#FFFFFF"
                        font.family: "Ubuntu Sans"
                        font.pixelSize: 62
                        font.weight: Font.Bold
                    }

                    Text {
                        text: ":"
                        color: "#EF2929"
                        font.family: "Ubuntu Sans"
                        font.pixelSize: 56
                        font.weight: Font.Bold
                    }

                    Text {
                        text: root.minutesText
                        color: "#FF651C"
                        font.family: "Ubuntu Sans"
                        font.pixelSize: 62
                        font.weight: Font.Light
                    }
                }

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 240
                    height: 2
                    radius: 1
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "#008D080D" }
                        GradientStop { position: 0.25; color: "#8D080D" }
                        GradientStop { position: 0.55; color: "#EF2929" }
                        GradientStop { position: 0.85; color: "#FF651C" }
                        GradientStop { position: 1.0; color: "#00FF651C" }
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.dateText
                    color: "#F0EBEE"
                    font.family: "Ubuntu Sans"
                    font.pixelSize: 12
                    font.letterSpacing: 2.2
                }
            }
        }
    }
}
