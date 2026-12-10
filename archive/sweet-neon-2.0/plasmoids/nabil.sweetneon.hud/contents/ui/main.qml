import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    property int cpuPercent: 0
    property int ramPercent: 0
    property string ramDetail: "--"
    property string activeMode: "neon"

    readonly property string helperCmd: "/home/nabil-lunix/.local/bin/sweet-mode-switch.sh"

    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: compactRepresentation

    Plasma5Support.DataSource {
        id: statsSource
        engine: "executable"
        connectedSources: [root.helperCmd + " stats"]
        interval: 2500

        onNewData: (sourceName, data) => {
            if (data["exit code"] === 0 && data["stdout"]) {
                const parts = data["stdout"].trim().split("|")
                if (parts.length >= 4) {
                    root.cpuPercent = parseInt(parts[0]) || 0
                    root.ramPercent = parseInt(parts[1]) || 0
                    root.ramDetail = parts[2]
                    root.activeMode = parts[3]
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
            width: pillRow.implicitWidth + 16
            height: Math.min(parent.height - 6, 30)
            radius: height / 2
            color: mouseArea.containsMouse ? "#40C50ED2" : "#B8161925"
            border.color: mouseArea.containsMouse ? "#E65CF0" : "#99C50ED2"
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
                        color: root.cpuPercent > 80 ? "#ED254E" : "#00C1E4"
                    }
                    Text {
                        text: root.cpuPercent + "%"
                        color: "#D3DAE3"
                        font.family: "Hack"
                        font.pixelSize: 11
                        font.bold: true
                    }
                }

                Rectangle {
                    width: 1
                    height: 12
                    color: "#44D3DAE3"
                }

                RowLayout {
                    spacing: 4
                    Rectangle {
                        width: 7
                        height: 7
                        radius: 4
                        color: root.ramPercent > 85 ? "#ED254E" : "#C50ED2"
                    }
                    Text {
                        text: root.ramPercent + "%"
                        color: "#D3DAE3"
                        font.family: "Hack"
                        font.pixelSize: 11
                        font.bold: true
                    }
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
        Layout.minimumWidth: 270
        Layout.minimumHeight: 210
        Layout.preferredWidth: 270
        Layout.preferredHeight: 215

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "SWEET NEON HUD"
                    color: "#E65CF0"
                    font.family: "Ubuntu Sans"
                    font.pixelSize: 12
                    font.bold: true
                    font.letterSpacing: 1.2
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: root.activeMode === "nordic" ? "Nordic" : "Neon"
                    color: "#71F79F"
                    font.family: "Hack"
                    font.pixelSize: 11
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
                        color: "#D3DAE3"
                        font.family: "Ubuntu Sans"
                        font.pixelSize: 12
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: root.cpuPercent + "%"
                        color: "#00C1E4"
                        font.family: "Hack"
                        font.pixelSize: 12
                        font.bold: true
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    height: 8
                    radius: 4
                    color: "#2A2F45"
                    Rectangle {
                        width: parent.width * Math.min(root.cpuPercent, 100) / 100
                        height: parent.height
                        radius: 4
                        color: root.cpuPercent > 80 ? "#ED254E" : "#00C1E4"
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
                        color: "#D3DAE3"
                        font.family: "Ubuntu Sans"
                        font.pixelSize: 12
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: root.ramDetail + " (" + root.ramPercent + "%)"
                        color: "#E65CF0"
                        font.family: "Hack"
                        font.pixelSize: 11
                        font.bold: true
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    height: 8
                    radius: 4
                    color: "#2A2F45"
                    Rectangle {
                        width: parent.width * Math.min(root.ramPercent, 100) / 100
                        height: parent.height
                        radius: 4
                        color: root.ramPercent > 85 ? "#ED254E" : "#C50ED2"
                        Behavior on width { NumberAnimation { duration: 300 } }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: "#33C50ED2"
            }

            // Quick Mode Switcher
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    height: 32
                    radius: 8
                    color: root.activeMode === "neon" ? "#45C50ED2" : "#24293D"
                    border.color: root.activeMode === "neon" ? "#C50ED2" : "#44D3DAE3"
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "Sweet Neon"
                        color: "#FEFEFE"
                        font.family: "Ubuntu Sans"
                        font.pixelSize: 12
                        font.bold: root.activeMode === "neon"
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.activeMode = "neon"
                            actionSource.run(root.helperCmd + " neon")
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 32
                    radius: 8
                    color: root.activeMode === "nordic" ? "#455E81AC" : "#24293D"
                    border.color: root.activeMode === "nordic" ? "#88C0D0" : "#44D3DAE3"
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "Nordic Focus"
                        color: "#FEFEFE"
                        font.family: "Ubuntu Sans"
                        font.pixelSize: 12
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
