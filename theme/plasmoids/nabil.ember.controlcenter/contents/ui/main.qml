import QtQuick
import org.kde.plasma.private.mpris as Mpris
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.bluezqt as BluezQt
import org.kde.plasma.plasma5support as Plasma5Support
import "NabilEmber"

PlasmoidItem {
    id: root

    Mpris.Mpris2Model { id: media }
    readonly property var player: media.currentPlayer
    property int volumePercent: 0
    property bool volumeMuted: false
    property string audioState: "loading"
    property string audioError: ""
    readonly property bool audioAvailable: audioState === "available"
    property int brightnessPercent: 50
    property int brightnessMax: 10000
    property string brightnessState: "loading"
    property string brightnessError: ""
    readonly property bool brightnessAvailable: brightnessState === "available"
    property int batteryPercent: -1
    property string batteryStatus: ""
    property string activeTheme: "ember"
    property string activePerf: "balanced"
    readonly property string cli: '"$HOME/.local/bin/nabil-os"'

    // Request sequencing prevents late async replies from overwriting newer user input.
    property int requestCounter: 0
    property int volumeReadToken: 0
    property int volumeWriteToken: 0
    property int brightnessReadToken: 0
    property int brightnessWriteToken: 0
    property int stateReadToken: 0
    property int batteryReadToken: 0

    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: compactRepresentation

    function nextToken() {
        requestCounter += 1
        return requestCounter
    }

    function withToken(cmd, token) {
        return cmd + " # nabil-req=" + token
    }

    function tokenFrom(sourceName) {
        const m = sourceName.match(/# nabil-req=(\d+)/)
        return m ? parseInt(m[1], 10) : -1
    }

    // Native event-driven Wi-Fi & Bluetooth interfaces (zero polling)
    PlasmaNM.EnabledConnections { id: nmEnabled }
    PlasmaNM.Handler { id: nmHandler }

    // One-shot command runner: only queried when popup opens or user acts (zero polling)
    Plasma5Support.DataSource {
        id: cmdRunner
        engine: "executable"

        onNewData: (sourceName, data) => {
            const code = data["exit code"]
            const out = (data["stdout"] || "").trim()
            const err = (data["stderr"] || "").trim()
            const token = root.tokenFrom(sourceName)

            if (sourceName.indexOf("wpctl get-volume") !== -1) {
                if (token === root.volumeReadToken) {
                    const m = code === 0 ? out.match(/Volume:\s*([0-9.]+)/) : null
                    if (m) {
                        root.volumePercent = Math.min(100, Math.round(parseFloat(m[1]) * 100))
                        root.volumeMuted = out.indexOf("MUTED") !== -1
                        root.audioState = "available"
                        root.audioError = ""
                    } else if (out.indexOf("__NABIL_NO_WPCTL__") !== -1) {
                        root.audioState = "unavailable"
                        root.audioError = "wpctl missing"
                    } else if (out.indexOf("__NABIL_NO_AUDIO__") !== -1) {
                        root.audioState = "unavailable"
                        root.audioError = "No audio device"
                    } else {
                        root.audioState = "unavailable"
                        root.audioError = err !== "" ? "Audio query failed" : "Unavailable"
                    }
                }
            } else if (sourceName.indexOf("wpctl set-volume") !== -1 || sourceName.indexOf("wpctl set-mute") !== -1) {
                if (code !== 0 && token === root.volumeWriteToken) {
                    root.audioState = "unavailable"
                    root.audioError = "Audio command failed"
                }
            } else if (sourceName.indexOf("BrightnessControl") !== -1 && sourceName.indexOf("setBrightness") === -1) {
                if (token === root.brightnessReadToken) {
                    const parts = code === 0 ? out.split("|") : []
                    if (parts.length >= 2) {
                        const cur = parseInt(parts[0])
                        const mx = parseInt(parts[1])
                        if (Number.isFinite(cur) && Number.isFinite(mx) && mx > 0) {
                            root.brightnessMax = mx
                            root.brightnessPercent = Math.max(1, Math.min(100, Math.round((cur * 100) / mx)))
                            root.brightnessState = "available"
                            root.brightnessError = ""
                        } else {
                            root.brightnessState = "unavailable"
                            root.brightnessError = "Unavailable"
                        }
                    } else {
                        root.brightnessState = "unavailable"
                        root.brightnessError = err !== "" ? "Brightness query failed" : "Unavailable"
                    }
                }
            } else if (sourceName.indexOf("setBrightness") !== -1) {
                if (code !== 0 && token === root.brightnessWriteToken) {
                    root.brightnessState = "unavailable"
                    root.brightnessError = "Brightness command failed"
                }
            } else if (sourceName.indexOf("power_supply") !== -1) {
                if (token === root.batteryReadToken) {
                    const parts = code === 0 ? out.split("|") : []
                    if (parts.length >= 2) {
                        const pct = parseInt(parts[0])
                        if (Number.isFinite(pct)) {
                            root.batteryPercent = Math.max(0, Math.min(100, pct))
                            root.batteryStatus = parts[1] || ""
                        }
                    } else {
                        root.batteryPercent = -1
                        root.batteryStatus = ""
                    }
                }
            } else if (sourceName.indexOf("ui-state") !== -1) {
                if (token === root.stateReadToken && code === 0) {
                    const state = out.split("\n")
                    if (state.length >= 2) {
                        root.activeTheme = state[0] || "ember"
                        root.activePerf = state[1] || "balanced"
                    }
                }
            }
            disconnectSource(sourceName)
        }

        function run(cmd) { connectSource(cmd) }
    }

    function refreshOnOpen() {
        const stateToken = nextToken()
        root.stateReadToken = stateToken
        cmdRunner.run(withToken(cli + " ui-state", stateToken))

        const audioToken = nextToken()
        root.volumeReadToken = audioToken
        if (root.audioState !== "available") root.audioState = "loading"
        cmdRunner.run(withToken("if ! command -v wpctl >/dev/null 2>&1; then printf '__NABIL_NO_WPCTL__'; else timeout 3 wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || printf '__NABIL_NO_AUDIO__'; fi", audioToken))

        const brightnessToken = nextToken()
        root.brightnessReadToken = brightnessToken
        if (root.brightnessState !== "available") root.brightnessState = "loading"
        cmdRunner.run(withToken("if ! command -v qdbus6 >/dev/null 2>&1; then printf '|'; else b=$(timeout 3 qdbus6 org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/BrightnessControl brightness 2>/dev/null); m=$(timeout 3 qdbus6 org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/BrightnessControl brightnessMax 2>/dev/null); if [ -n \"$b\" ] && [ -n \"$m\" ]; then printf '%s|%s' \"$b\" \"$m\"; else printf '|'; fi; fi", brightnessToken))

        const batteryToken = nextToken()
        root.batteryReadToken = batteryToken
        cmdRunner.run(withToken("b=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -n1); if [ -n \"$b\" ]; then printf '%s|%s' \"$(cat \"$b/capacity\")\" \"$(cat \"$b/status\")\"; else exit 1; fi", batteryToken))
    }

    onExpandedChanged: if (expanded) refreshOnOpen()
    Component.onCompleted: if (expanded) refreshOnOpen()

    function applyVolume() {
        if (!root.audioAvailable) return
        const token = nextToken()
        root.volumeWriteToken = token
        cmdRunner.run(withToken("timeout 3 wpctl set-volume @DEFAULT_AUDIO_SINK@ " + (root.volumePercent / 100.0).toFixed(2), token))
    }
    function applyBrightness() {
        if (!root.brightnessAvailable) return
        const rawVal = Math.round((root.brightnessPercent * root.brightnessMax) / 100)
        const token = nextToken()
        root.brightnessWriteToken = token
        cmdRunner.run(withToken("timeout 3 qdbus6 org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/BrightnessControl setBrightness " + rawVal, token))
    }

    // Debounced hardware writes: one subprocess per drag, not per step
    Timer {
        id: volumeDebounce
        interval: 120
        repeat: false
        onTriggered: root.applyVolume()
    }
    Timer {
        id: brightnessDebounce
        interval: 120
        repeat: false
        onTriggered: root.applyBrightness()
    }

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
        opacity: root.expanded ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: EmberTokens.lowResource ? 0 : 220 } }
        Layout.minimumWidth: 354
        Layout.minimumHeight: 448
        Layout.preferredWidth: 376
        Layout.preferredHeight: 464
        radius: EmberTokens.radiusMd

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: EmberTokens.spaceMd + 2
            spacing: EmberTokens.spaceSm

            // Header
            RowLayout {
                Layout.fillWidth: true
                GlassSectionHeader {
                    Layout.fillWidth: true
                    text: "Control Center"
                }
                GlassStatusIndicator {
                    visible: root.batteryPercent >= 0
                    status: root.batteryStatus === "Charging" ? "ok" : (root.batteryPercent <= 20 ? "danger" : "highlight")
                    text: (root.batteryStatus === "Charging" ? "⚡ " : "") + root.batteryPercent + "%"
                    accessibleName: "Battery " + root.batteryPercent + "%"
                }
            }

            // Wi-Fi & Bluetooth Toggles
            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                GlassToggle {
                    Layout.fillWidth: true
                    text: "Wi-Fi"
                    checked: nmEnabled.wirelessEnabled
                    onToggled: (value) => nmHandler.enableWireless(value)
                }

                GlassToggle {
                    Layout.fillWidth: true
                    text: "Bluetooth"
                    checked: !BluezQt.Manager.bluetoothBlocked
                    onToggled: (value) => BluezQt.Manager.bluetoothBlocked = !value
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
                        text: root.audioAvailable && root.volumeMuted ? "Audio (Muted)" : "Audio"
                        color: root.audioAvailable ? EmberTokens.textSecondary : EmberTokens.textMuted
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeBody
                        font.weight: EmberTokens.weightMedium
                    }
                    Item { Layout.fillWidth: true }
                    GlassButton {
                        text: root.volumeMuted ? "Unmute" : "Mute"
                        compact: true
                        enabled: root.audioAvailable
                        active: root.volumeMuted
                        onClicked: {
                            if (!root.audioAvailable) return
                            root.volumeMuted = !root.volumeMuted
                            root.volumeReadToken = root.nextToken()
                            const token = root.nextToken()
                            root.volumeWriteToken = token
                            cmdRunner.run(withToken("timeout 3 wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", token))
                        }
                    }
                    Text {
                        text: root.audioState === "loading"
                            ? "Loading…"
                            : (root.audioState === "unavailable" ? (root.audioError || "Unavailable") : root.volumePercent + "%")
                        color: root.audioAvailable ? EmberTokens.orangeGlow : EmberTokens.textMuted
                        font.family: EmberTokens.fontMono
                        font.pixelSize: EmberTokens.typeMetricCompact
                        font.weight: EmberTokens.weightDemiBold
                    }
                }
                GlassSlider {
                    id: volumeSlider
                    Layout.fillWidth: true
                    enabled: root.audioAvailable
                    opacity: enabled ? 1 : 0.48
                    from: 0; to: 100; stepSize: 2
                    value: root.volumePercent
                    Accessible.name: "Volume"
                    onMoved: {
                        if (!root.audioAvailable) return
                        root.volumeReadToken = root.nextToken()
                        root.volumePercent = Math.round(value)
                        volumeDebounce.restart()
                    }
                    onPressedChanged: if (!pressed && volumeDebounce.running) { volumeDebounce.stop(); root.applyVolume() }
                }
                Connections {
                    target: root
                    function onVolumePercentChanged() {
                        if (Math.abs(volumeSlider.value - root.volumePercent) > 0.5) volumeSlider.value = root.volumePercent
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
                        color: root.brightnessAvailable ? EmberTokens.textSecondary : EmberTokens.textMuted
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeBody
                        font.weight: EmberTokens.weightMedium
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: root.brightnessState === "loading"
                            ? "Loading…"
                            : (root.brightnessAvailable ? (root.brightnessPercent + "%") : (root.brightnessError || "Unavailable"))
                        color: root.brightnessAvailable ? EmberTokens.crimson : EmberTokens.textMuted
                        font.family: EmberTokens.fontMono
                        font.pixelSize: EmberTokens.typeMetricCompact
                        font.weight: EmberTokens.weightDemiBold
                    }
                }
                GlassSlider {
                    id: brightnessSlider
                    Layout.fillWidth: true
                    enabled: root.brightnessAvailable
                    opacity: enabled ? 1 : 0.48
                    from: 5; to: 100; stepSize: 5
                    value: root.brightnessPercent
                    Accessible.name: "Brightness"
                    onMoved: {
                        if (!root.brightnessAvailable) return
                        root.brightnessReadToken = root.nextToken()
                        root.brightnessPercent = Math.round(value)
                        brightnessDebounce.restart()
                    }
                    onPressedChanged: if (!pressed && brightnessDebounce.running) { brightnessDebounce.stop(); root.applyBrightness() }
                }
                Connections {
                    target: root
                    function onBrightnessPercentChanged() {
                        if (Math.abs(brightnessSlider.value - root.brightnessPercent) > 0.5) brightnessSlider.value = root.brightnessPercent
                    }
                }
            }

            // Battery Bar
            GlassProgressBar {
                Layout.fillWidth: true
                visible: root.batteryPercent >= 0
                value: root.batteryPercent
                accessibleName: "Battery level"
                accentStart: EmberTokens.deepRed
                accentEnd: root.batteryStatus === "Charging" ? EmberTokens.statusOk : EmberTokens.orangeGlow
            }

            GlassDivider { Layout.fillWidth: true }

            RowLayout {
                Layout.fillWidth: true
                visible: !!root.player
                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: root.player ? root.player.track || root.player.identity || "Media" : ""
                    color: EmberTokens.textPrimary
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeBody
                }
                GlassIconButton {
                    icon: "‹"
                    accessibleName: "Previous"
                    enabled: !!root.player
                    buttonSize: EmberTokens.controlHeightCompact
                    onClicked: root.player.Previous()
                }
                GlassIconButton {
                    icon: root.player && root.player.playbackStatus === Mpris.PlaybackStatus.Playing ? "❚❚" : "▶"
                    accessibleName: root.player && root.player.playbackStatus === Mpris.PlaybackStatus.Playing ? "Pause" : "Play"
                    active: root.player && root.player.playbackStatus === Mpris.PlaybackStatus.Playing
                    enabled: !!root.player
                    buttonSize: EmberTokens.controlHeightCompact
                    iconSize: EmberTokens.textSm
                    onClicked: root.player.PlayPause()
                }
                GlassIconButton {
                    icon: "›"
                    accessibleName: "Next"
                    enabled: !!root.player
                    buttonSize: EmberTokens.controlHeightCompact
                    onClicked: root.player.Next()
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Repeater {
                    model: ["Ember", "Ice", "Minimal", "Nordic"]
                    GlassButton {
                        required property string modelData
                        text: modelData
                        compact: true
                        active: root.activeTheme === modelData.toLowerCase()
                        Layout.fillWidth: true
                        onClicked: {
                            root.stateReadToken = root.nextToken()
                            root.activeTheme = modelData.toLowerCase()
                            cmdRunner.run(root.cli + " theme " + modelData.toLowerCase())
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                GlassButton {
                    text: "Low resource"
                    compact: true
                    active: root.activePerf === "low"
                    Layout.fillWidth: true
                    onClicked: {
                        root.stateReadToken = root.nextToken()
                        const next = root.activePerf === "low" ? "balanced" : "low"
                        root.activePerf = next
                        cmdRunner.run(root.cli + " perf " + next)
                    }
                }
                GlassButton {
                    text: "Ember Settings"
                    compact: true
                    Layout.fillWidth: true
                    onClicked: cmdRunner.run(root.cli + " settings")
                }
            }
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
