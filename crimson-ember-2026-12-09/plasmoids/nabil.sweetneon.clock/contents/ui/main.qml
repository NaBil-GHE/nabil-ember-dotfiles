import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as Plasma5Support

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    property string hoursText: "00"
    property string minutesText: "00"
    property string secondsText: "00"
    property string dateText: ""
    property string greetingText: "WELCOME, NABIL"
    property bool colonVisible: true
    property int batteryPercent: -1
    property string batteryStatus: ""

    function updateClock() {
        const now = new Date()
        const h = now.getHours()
        root.hoursText = Qt.formatTime(now, "hh")
        root.minutesText = Qt.formatTime(now, "mm")
        root.secondsText = Qt.formatTime(now, "ss")
        root.dateText = Qt.formatDate(now, "dddd  •  dd MMM yyyy").toUpperCase()
        root.colonVisible = !root.colonVisible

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
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.updateClock()
    }

    Plasma5Support.DataSource {
        id: batterySource
        engine: "executable"
        connectedSources: ["cat /sys/class/power_supply/BAT0/capacity /sys/class/power_supply/BAT0/status 2>/dev/null | paste -sd '|' -"]
        interval: 60000

        onNewData: (sourceName, data) => {
            if (data["exit code"] === 0 && data["stdout"]) {
                const parts = data["stdout"].trim().split("|")
                if (parts.length >= 2) {
                    root.batteryPercent = parseInt(parts[0]) || 0
                    root.batteryStatus = parts[1]
                }
            }
        }
    }

    fullRepresentation: Item {
        Layout.minimumWidth: 340
        Layout.minimumHeight: 185
        Layout.preferredWidth: 400
        Layout.preferredHeight: 200

        Rectangle {
            anchors.centerIn: parent
            width: contentCol.implicitWidth + 48
            height: contentCol.implicitHeight + 32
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
                        opacity: root.colonVisible ? 1.0 : 0.3
                        font.family: "Ubuntu Sans"
                        font.pixelSize: 56
                        font.weight: Font.Bold
                        Behavior on opacity { NumberAnimation { duration: 250 } }
                    }

                    Text {
                        text: root.minutesText
                        color: "#FF651C"
                        font.family: "Ubuntu Sans"
                        font.pixelSize: 62
                        font.weight: Font.Light
                    }

                    Text {
                        text: root.secondsText
                        color: "#B3F0EBEE"
                        font.family: "Hack"
                        font.pixelSize: 17
                        Layout.alignment: Qt.AlignBottom
                        Layout.bottomMargin: 11
                        Layout.leftMargin: 4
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

                // Battery indicator row
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 2
                    visible: root.batteryPercent >= 0
                    spacing: 8

                    Text {
                        text: (root.batteryStatus === "Charging" ? "⚡ " : "") + "BAT"
                        color: root.batteryStatus === "Charging" ? "#71F79F" : "#9C959E"
                        font.family: "Hack"
                        font.pixelSize: 11
                        font.bold: true
                    }

                    Rectangle {
                        width: 90
                        height: 6
                        radius: 3
                        color: "#25232C"

                        Rectangle {
                            width: parent.width * Math.min(Math.max(root.batteryPercent, 0), 100) / 100
                            height: parent.height
                            radius: 3
                            color: root.batteryStatus === "Charging" ? "#71F79F" : (root.batteryPercent <= 20 ? "#EF2929" : "#FF651C")
                            Behavior on width { NumberAnimation { duration: 400 } }
                        }
                    }

                    Text {
                        text: root.batteryPercent + "%"
                        color: root.batteryPercent <= 20 ? "#EF2929" : "#F0EBEE"
                        font.family: "Hack"
                        font.pixelSize: 11
                        font.bold: true
                    }
                }
            }
        }
    }
}
