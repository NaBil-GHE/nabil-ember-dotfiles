import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.ksysguard.sensors as Sensors
import org.kde.plasma.plasma5support as Plasma5Support
import "NabilEmber"

PlasmoidItem {
    id: root

    property string activeMode: "ember"
    readonly property int sensorRateLimit: EmberTokens.lowResource ? 5000 : 2500

    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: compactRepresentation

    // Native KSysGuard sensors (zero shell subprocess polling; paused when hidden)
    Sensors.Sensor {
        id: cpuSensor
        sensorId: "cpu/all/usage"
        enabled: root.visible
        updateRateLimit: root.sensorRateLimit
    }

    Sensors.Sensor {
        id: ramPctSensor
        sensorId: "memory/physical/usedPercent"
        enabled: root.visible
        updateRateLimit: root.sensorRateLimit
    }

    Sensors.Sensor {
        id: ramUsedSensor
        sensorId: "memory/physical/used"
        enabled: root.expanded && root.visible
        updateRateLimit: root.sensorRateLimit
    }

    Sensors.Sensor {
        id: ramTotalSensor
        sensorId: "memory/physical/total"
        enabled: root.expanded && root.visible
        updateRateLimit: 30000
    }

    Sensors.Sensor {
        id: tempSensor
        sensorId: "cpu/all/averageTemperature"
        enabled: root.visible
        updateRateLimit: root.sensorRateLimit
    }

    Sensors.Sensor {
        id: netDownSensor
        sensorId: "network/all/download"
        enabled: root.expanded && root.visible
        updateRateLimit: root.sensorRateLimit
    }

    Sensors.Sensor {
        id: netUpSensor
        sensorId: "network/all/upload"
        enabled: root.expanded && root.visible
        updateRateLimit: root.sensorRateLimit
    }

    // One-shot action runner only invoked on explicit button click (zero polling)
    Plasma5Support.DataSource {
        id: actionSource
        engine: "executable"
        onNewData: (sourceName, data) => disconnectSource(sourceName)
        function run(cmd) { connectSource(cmd) }
    }

    readonly property int cpuPct: Math.round(Number(cpuSensor.value) || 0)
    readonly property int ramPct: Math.round(Number(ramPctSensor.value) || 0)
    readonly property int cpuTemp: Math.round(Number(tempSensor.value) || 0)

    compactRepresentation: Item {
        Layout.minimumWidth: pillRow.implicitWidth + 20
        Layout.preferredWidth: pillRow.implicitWidth + 20
        Layout.fillHeight: true

        GlassPill {
            anchors.centerIn: parent
            width: pillRow.implicitWidth + 18
            height: Math.min(parent.height - 6, 30)
            hovered: mouseArea.containsMouse
            active: root.expanded

            RowLayout {
                id: pillRow
                anchors.centerIn: parent
                spacing: EmberTokens.spaceSm

                RowLayout {
                    spacing: EmberTokens.spaceXs
                    Rectangle {
                        width: 7; height: 7; radius: 4
                        color: root.cpuPct > 80 ? EmberTokens.statusDanger : EmberTokens.orangeGlow
                    }
                    Text {
                        text: root.cpuPct + "%"
                        color: EmberTokens.textSecondary
                        font.family: EmberTokens.fontMono
                        font.pixelSize: EmberTokens.textSm
                        font.bold: true
                    }
                }

                Rectangle { width: 1; height: 12; color: EmberTokens.borderSubtle }

                RowLayout {
                    spacing: EmberTokens.spaceXs
                    Rectangle {
                        width: 7; height: 7; radius: 4
                        color: EmberTokens.crimson
                    }
                    Text {
                        text: root.ramPct + "%"
                        color: EmberTokens.textSecondary
                        font.family: EmberTokens.fontMono
                        font.pixelSize: EmberTokens.textSm
                        font.bold: true
                    }
                }

                Rectangle {
                    visible: root.cpuTemp > 0
                    width: 1; height: 12; color: EmberTokens.borderSubtle
                }

                Text {
                    visible: root.cpuTemp > 0
                    text: root.cpuTemp + "°C"
                    color: root.cpuTemp >= 75 ? EmberTokens.statusDanger : EmberTokens.orangeGlow
                    font.family: EmberTokens.fontMono
                    font.pixelSize: EmberTokens.textSm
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

    fullRepresentation: GlassSurface {
        opacity: root.expanded ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: EmberTokens.lowResource ? 0 : 180 } }
        Layout.minimumWidth: 290
        Layout.minimumHeight: 265
        Layout.preferredWidth: 295
        Layout.preferredHeight: 270
        radius: EmberTokens.radiusMd

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: EmberTokens.spaceMd + 2
            spacing: EmberTokens.spaceMd - 1

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "System activity"
                    color: EmberTokens.textPrimary
                    font.family: EmberTokens.fontUi
                    font.pixelSize: 19
                    font.bold: true
                    font.letterSpacing: 1.2
                }
                Item { Layout.fillWidth: true }
                Rectangle {
                    visible: root.cpuTemp > 0
                    width: tempBadgeText.implicitWidth + 12
                    height: 20
                    radius: 10
                    color: root.cpuTemp >= 75 ? EmberTokens.surfaceActive : "#30FF651C"
                    border.color: root.cpuTemp >= 75 ? EmberTokens.crimson : EmberTokens.orangeGlow
                    border.width: 1
                    Text {
                        id: tempBadgeText
                        anchors.centerIn: parent
                        text: root.cpuTemp + "°C"
                        color: EmberTokens.textPrimary
                        font.family: EmberTokens.fontMono
                        font.pixelSize: EmberTokens.textXs
                        font.bold: true
                    }
                }
            }

            // CPU
            ColumnLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceXs
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "CPU"; color: EmberTokens.textSecondary; font.family: EmberTokens.fontUi; font.pixelSize: EmberTokens.textMd }
                    Item { Layout.fillWidth: true }
                    Text { text: root.cpuPct + "%"; color: EmberTokens.orangeGlow; font.family: EmberTokens.fontMono; font.pixelSize: EmberTokens.textMd; font.bold: true }
                }
                GlassProgressBar {
                    Layout.fillWidth: true
                    value: root.cpuPct
                    accentStart: EmberTokens.orangeGlow
                    accentEnd: root.cpuPct > 80 ? EmberTokens.crimson : EmberTokens.orangeGlow
                    useGradient: false
                }
            }

            // RAM
            ColumnLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceXs
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "RAM"; color: EmberTokens.textSecondary; font.family: EmberTokens.fontUi; font.pixelSize: EmberTokens.textMd }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: (ramUsedSensor.formattedValue ? (ramUsedSensor.formattedValue + " / " + ramTotalSensor.formattedValue + " ") : "") + "(" + root.ramPct + "%)"
                        color: EmberTokens.crimson
                        font.family: EmberTokens.fontMono
                        font.pixelSize: EmberTokens.textSm
                        font.bold: true
                    }
                }
                GlassProgressBar {
                    Layout.fillWidth: true
                    value: root.ramPct
                    accentStart: EmberTokens.deepRed
                    accentEnd: EmberTokens.crimson
                }
            }

            // Network (active only when popup is expanded)
            Rectangle {
                Layout.fillWidth: true
                height: 40
                radius: EmberTokens.radiusSm
                color: EmberTokens.surfaceCard
                border.color: EmberTokens.borderSubtle
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    Text { text: "NET"; color: EmberTokens.textMuted; font.family: EmberTokens.fontMono; font.pixelSize: EmberTokens.textXs }
                    Item { Layout.fillWidth: true }
                    Text { text: "↓ " + (netDownSensor.formattedValue || "0 B/s"); color: EmberTokens.orangeGlow; font.family: EmberTokens.fontMono; font.pixelSize: EmberTokens.textSm; font.bold: true }
                    Text { text: "↑ " + (netUpSensor.formattedValue || "0 B/s"); color: EmberTokens.crimson; font.family: EmberTokens.fontMono; font.pixelSize: EmberTokens.textSm; font.bold: true }
                }
            }

            GlassDivider { Layout.fillWidth: true }

            // Quick Theme Switcher
            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                GlassButton {
                    Layout.fillWidth: true
                    text: "Nabil Ember"
                    active: root.activeMode === "ember"
                    compact: true
                    onClicked: {
                        root.activeMode = "ember"
                        actionSource.run("nabil-os mode ember")
                    }
                }

                GlassButton {
                    Layout.fillWidth: true
                    text: "Nordic"
                    active: root.activeMode === "nordic"
                    compact: true
                    onClicked: {
                        root.activeMode = "nordic"
                        actionSource.run("nabil-os mode nordic")
                    }
                }
            }
        }
    }
}
