import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as Plasma5Support

PlasmoidItem {
    id: root

    property int cpuPercent: 0
    property int ramPercent: 0
    property string ramDetail: "--"
    property string activeMode: "crimson"
    property int cpuTemp: 0
    property string netDown: "0B/s"
    property string netUp: "0B/s"
    property string netIface: "--"

    readonly property string helperCmd: "/home/nabil-lunix/.local/bin/sweet-mode-switch.sh"

    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: compactRepresentation

    Plasma5Support.DataSource {
        id: statsSource
        engine: "executable"
        connectedSources: [root.helperCmd + " stats"]
        interval: 5000

        onNewData: (sourceName, data) => {
            if (data["exit code"] === 0 && data["stdout"]) {
                const parts = data["stdout"].trim().split("|")
                if (parts.length >= 8) {
                    root.cpuPercent = parseInt(parts[0]) || 0
                    root.ramPercent = parseInt(parts[1]) || 0
                    root.ramDetail = parts[2]
                    root.activeMode = parts[3]
                    root.cpuTemp = parseInt(parts[4]) || 0
                    root.netDown = parts[5]
                    root.netUp = parts[6]
                    root.netIface = parts[7]
                }
            }
        }
    }

    Plasma5Support.DataSource {
        id: actionSource
        engine: "executable"
        onNewData: (sourceName, data) => {
            disconnectSource(sourceName)
        }
        function run(cmd) {
            connectSource(cmd)
        }
    }

    compactRepresentation: Item {
        id: compactRoot
        Layout.minimumWidth: pillRow.implicitWidth + 20
        Layout.preferredWidth: pillRow.implicitWidth + 20
        Layout.fillHeight: true

        Rectangle {
            id: pillBg
            anchors.centerIn: parent
            width: pillRow.implicitWidth + 18
            height: Math.min(parent.height - 6, 30)
            radius: height / 2
            color: mouseArea.containsMouse ? "#45EF2929" : "#CC151419"
            border.color: mouseArea.containsMouse ? "#FF651C" : "#AAEF2929"
            border.width: 1

            Behavior on color { ColorAnimation { duration: 150 } }
            Behavior on border.color { ColorAnimation { duration: 150 } }

            RowLayout {
                id: pillRow
                anchors.centerIn: parent
                spacing: 8

                RowLayout {
                    spacing: 4
                    Rectangle {
                        width: 7
                        height: 7
                        radius: 4
                        color: root.cpuPercent > 80 ? "#EF2929" : "#FF651C"
                    }
                    Text {
                        text: root.cpuPercent + "%"
                        color: "#F0EBEE"
                        font.family: "Hack"
                        font.pixelSize: 11
                        font.bold: true
                    }
                }

                Rectangle {
                    width: 1
                    height: 12
                    color: "#668D080D"
                }

                RowLayout {
                    spacing: 4
                    Rectangle {
                        width: 7
                        height: 7
                        radius: 4
                        color: "#EF2929"
                    }
                    Text {
                        text: root.ramPercent + "%"
                        color: "#F0EBEE"
                        font.family: "Hack"
                        font.pixelSize: 11
                        font.bold: true
                    }
                }

                Rectangle {
                    width: 1
                    height: 12
                    color: "#668D080D"
                }

                Text {
                    text: root.cpuTemp + "°C"
                    color: root.cpuTemp >= 75 ? "#EF2929" : "#FF651C"
                    font.family: "Hack"
                    font.pixelSize: 11
                    font.bold: true
                }
            }
        }

        MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
        }
    }

    fullRepresentation: Item {
        Layout.minimumWidth: 285
        Layout.minimumHeight: 270
        Layout.preferredWidth: 285
        Layout.preferredHeight: 275

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 11

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "NABIL EMBER HUD"
                    color: "#EF2929"
                    font.family: "Ubuntu Sans"
                    font.pixelSize: 12
                    font.bold: true
                    font.letterSpacing: 1.2
                }
                Item { Layout.fillWidth: true }
                Rectangle {
                    width: tempBadgeText.implicitWidth + 12
                    height: 20
                    radius: 10
                    color: root.cpuTemp >= 75 ? "#45EF2929" : "#30FF651C"
                    border.color: root.cpuTemp >= 75 ? "#EF2929" : "#FF651C"
                    border.width: 1
                    Text {
                        id: tempBadgeText
                        anchors.centerIn: parent
                        text: root.cpuTemp + "°C"
                        color: "#FFFFFF"
                        font.family: "Hack"
                        font.pixelSize: 10
                        font.bold: true
                    }
                }
            }

            // CPU Bar
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "CPU"
                        color: "#F0EBEE"
                        font.family: "Ubuntu Sans"
                        font.pixelSize: 12
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: root.cpuPercent + "%"
                        color: "#FF651C"
                        font.family: "Hack"
                        font.pixelSize: 12
                        font.bold: true
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    height: 8
                    radius: 4
                    color: "#25232C"
                    Rectangle {
                        width: parent.width * Math.min(root.cpuPercent, 100) / 100
                        height: parent.height
                        radius: 4
                        color: root.cpuPercent > 80 ? "#EF2929" : "#FF651C"
                        Behavior on width { NumberAnimation { duration: 300 } }
                    }
                }
            }

            // RAM Bar
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "RAM"
                        color: "#F0EBEE"
                        font.family: "Ubuntu Sans"
                        font.pixelSize: 12
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: root.ramDetail + " (" + root.ramPercent + "%)"
                        color: "#EF2929"
                        font.family: "Hack"
                        font.pixelSize: 11
                        font.bold: true
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    height: 8
                    radius: 4
                    color: "#25232C"
                    Rectangle {
                        width: parent.width * Math.min(root.ramPercent, 100) / 100
                        height: parent.height
                        radius: 4
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: "#8D080D" }
                            GradientStop { position: 1.0; color: "#EF2929" }
                        }
                        Behavior on width { NumberAnimation { duration: 300 } }
                    }
                }
            }

            // Network Speed Card
            Rectangle {
                Layout.fillWidth: true
                height: 44
                radius: 10
                color: "#1E1C25"
                border.color: "#448D080D"
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Text {
                        text: root.netIface
                        color: "#9C959E"
                        font.family: "Hack"
                        font.pixelSize: 10
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: "↓ " + root.netDown
                        color: "#FF651C"
                        font.family: "Hack"
                        font.pixelSize: 11
                        font.bold: true
                    }

                    Text {
                        text: "↑ " + root.netUp
                        color: "#EF2929"
                        font.family: "Hack"
                        font.pixelSize: 11
                        font.bold: true
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: "#558D080D"
            }

            // Quick Mode Switcher
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    height: 32
                    radius: 8
                    color: root.activeMode !== "nordic" ? "#45EF2929" : "#1E1C25"
                    border.color: root.activeMode !== "nordic" ? "#EF2929" : "#44F0EBEE"
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "Nabil Ember"
                        color: "#FFFFFF"
                        font.family: "Ubuntu Sans"
                        font.pixelSize: 11
                        font.bold: root.activeMode !== "nordic"
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.activeMode = "crimson"
                            actionSource.run(root.helperCmd + " crimson")
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 32
                    radius: 8
                    color: root.activeMode === "nordic" ? "#455E81AC" : "#1E1C25"
                    border.color: root.activeMode === "nordic" ? "#88C0D0" : "#44F0EBEE"
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "Nordic Focus"
                        color: "#FFFFFF"
                        font.family: "Ubuntu Sans"
                        font.pixelSize: 11
                        font.bold: root.activeMode === "nordic"
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.activeMode = "nordic"
                            actionSource.run(root.helperCmd + " nordic")
                        }
                    }
                }
            }
        }
    }
}
