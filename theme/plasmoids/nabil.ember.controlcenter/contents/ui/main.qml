import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.bluezqt as BluezQt
import org.kde.plasma.plasma5support as Plasma5Support
import "NabilEmber"

PlasmoidItem {
    id: root

    property int volumePercent: 50
    property bool volumeMuted: false
    property int brightnessPercent: 50
    property int brightnessMax: 10000
    property int batteryPercent: -1
    property string batteryStatus: ""

    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: compactRepresentation

    // Native event-driven Wi-Fi & Bluetooth interfaces (zero polling)
    PlasmaNM.EnabledConnections { id: nmEnabled }
    PlasmaNM.Handler { id: nmHandler }

    // One-shot command runner: only queried when popup opens or user acts (zero polling)
    Plasma5Support.DataSource {
        id: cmdRunner
        engine: "executable"

        onNewData: (sourceName, data) => {
            if (data["exit code"] === 0 && data["stdout"]) {
                const out = data["stdout"].trim()
                if (sourceName.indexOf("wpctl get-volume") !== -1) {
                    const m = out.match(/Volume:\s*([0-9.]+)/)
                    if (m) root.volumePercent = Math.min(100, Math.round(parseFloat(m[1]) * 100))
                    root.volumeMuted = out.indexOf("MUTED") !== -1
                } else if (sourceName.indexOf("BrightnessControl") !== -1 && sourceName.indexOf("setBrightness") === -1) {
                    const parts = out.split("|")
                    if (parts.length >= 2) {
                        const cur = parseInt(parts[0]) || 0
                        const mx = parseInt(parts[1]) || 10000
                        root.brightnessMax = mx
                        root.brightnessPercent = mx > 0 ? Math.round((cur * 100) / mx) : 50
                    }
                } else if (sourceName.indexOf("power_supply") !== -1) {
                    const parts = out.split("|")
                    if (parts.length >= 2) {
                        root.batteryPercent = parseInt(parts[0]) || 0
                        root.batteryStatus = parts[1]
                    }
                }
            }
            disconnectSource(sourceName)
        }

        function run(cmd) { connectSource(cmd) }
    }

    function refreshOnOpen() {
        cmdRunner.run("wpctl get-volume @DEFAULT_AUDIO_SINK@")
        cmdRunner.run("printf '%s|%s' \"$(qdbus6 org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/BrightnessControl brightness 2>/dev/null || echo 5000)\" \"$(qdbus6 org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/BrightnessControl brightnessMax 2>/dev/null || echo 10000)\"")
        cmdRunner.run("b=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -n1); [ -n \"$b\" ] && printf '%s|%s' \"$(cat \"$b/capacity\")\" \"$(cat \"$b/status\")\"")
    }

    onExpandedChanged: if (expanded) refreshOnOpen()
    Component.onCompleted: if (expanded) refreshOnOpen()

    compactRepresentation: Item {
        Layout.minimumWidth: 36
        Layout.preferredWidth: 36
        Layout.fillHeight: true

        GlassPill {
            anchors.centerIn: parent
            width: 32
            height: Math.min(parent.height - 6, 30)
            hovered: compactMouse.containsMouse
            active: root.expanded

            Text {
                anchors.centerIn: parent
                text: "☰"
                color: EmberTokens.textPrimary
                font.pixelSize: 13
                font.bold: true
            }
        }

        MouseArea {
            id: compactMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
        }
    }

    fullRepresentation: GlassSurface {
        Layout.minimumWidth: 300
        Layout.minimumHeight: 310
        Layout.preferredWidth: 310
        Layout.preferredHeight: 320
        radius: EmberTokens.radiusMd

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: EmberTokens.spaceMd + 2
            spacing: EmberTokens.spaceMd

            // Header
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "EMBER CONTROL"
                    color: EmberTokens.crimson
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.textMd
                    font.bold: true
                    font.letterSpacing: 1.4
                }
                Item { Layout.fillWidth: true }
                Text {
                    visible: root.batteryPercent >= 0
                    text: (root.batteryStatus === "Charging" ? "⚡ " : "") + root.batteryPercent + "%"
                    color: root.batteryStatus === "Charging" ? EmberTokens.statusOk : (root.batteryPercent <= 20 ? EmberTokens.statusDanger : EmberTokens.orangeGlow)
                    font.family: EmberTokens.fontMono
                    font.pixelSize: EmberTokens.textSm
                    font.bold: true
                }
            }

            // Wi-Fi & Bluetooth Toggles
            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                GlassButton {
                    Layout.fillWidth: true
                    text: nmEnabled.wirelessEnabled ? "Wi-Fi: ON" : "Wi-Fi: OFF"
                    active: nmEnabled.wirelessEnabled
                    onClicked: nmHandler.enableWireless(!nmEnabled.wirelessEnabled)
                }

                GlassButton {
                    Layout.fillWidth: true
                    text: !BluezQt.Manager.bluetoothBlocked ? "Bluetooth: ON" : "Bluetooth: OFF"
                    active: !BluezQt.Manager.bluetoothBlocked
                    onClicked: BluezQt.Manager.bluetoothBlocked = !BluezQt.Manager.bluetoothBlocked
                }
            }

            GlassDivider { Layout.fillWidth: true }

            // Audio Slider
            ColumnLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceXs
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: root.volumeMuted ? "Audio (Muted)" : "Audio"
                        color: EmberTokens.textSecondary
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.textMd
                    }
                    Item { Layout.fillWidth: true }
                    GlassButton {
                        text: root.volumeMuted ? "Unmute" : "Mute"
                        compact: true
                        active: root.volumeMuted
                        onClicked: {
                            root.volumeMuted = !root.volumeMuted
                            cmdRunner.run("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
                        }
                    }
                    Text {
                        text: root.volumePercent + "%"
                        color: EmberTokens.orangeGlow
                        font.family: EmberTokens.fontMono
                        font.pixelSize: EmberTokens.textSm
                        font.bold: true
                    }
                }
                QQC2.Slider {
                    Layout.fillWidth: true
                    from: 0; to: 100; stepSize: 2
                    value: root.volumePercent
                    onMoved: {
                        root.volumePercent = Math.round(value)
                        cmdRunner.run("wpctl set-volume @DEFAULT_AUDIO_SINK@ " + (root.volumePercent / 100.0).toFixed(2))
                    }
                }
            }

            // Brightness Slider
            ColumnLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceXs
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Brightness"
                        color: EmberTokens.textSecondary
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.textMd
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: root.brightnessPercent + "%"
                        color: EmberTokens.crimson
                        font.family: EmberTokens.fontMono
                        font.pixelSize: EmberTokens.textSm
                        font.bold: true
                    }
                }
                QQC2.Slider {
                    Layout.fillWidth: true
                    from: 5; to: 100; stepSize: 5
                    value: root.brightnessPercent
                    onMoved: {
                        root.brightnessPercent = Math.round(value)
                        const rawVal = Math.round((root.brightnessPercent * root.brightnessMax) / 100)
                        cmdRunner.run("qdbus6 org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/BrightnessControl setBrightness " + rawVal)
                    }
                }
            }

            // Battery Bar
            GlassProgressBar {
                Layout.fillWidth: true
                visible: root.batteryPercent >= 0
                value: root.batteryPercent
                accentStart: EmberTokens.deepRed
                accentEnd: root.batteryStatus === "Charging" ? EmberTokens.statusOk : EmberTokens.orangeGlow
            }

            GlassDivider { Layout.fillWidth: true }

            // System Settings & Lock
            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                GlassButton {
                    Layout.fillWidth: true
                    text: "System Settings"
                    compact: true
                    onClicked: {
                        root.expanded = false
                        cmdRunner.run("systemsettings")
                    }
                }

                GlassButton {
                    text: "Lock"
                    compact: true
                    onClicked: {
                        root.expanded = false
                        cmdRunner.run("loginctl lock-session")
                    }
                }
            }
        }
    }
}
