pragma ComponentBehavior: Bound
import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.bluezqt as BluezQt
import org.kde.plasma.plasma5support as Plasma5Support
import "NabilEmber"
import "NabilControlCenter"

PlasmoidItem {
    id: root

    // Event-driven media and network/Bluetooth state (zero polling)
    Mpris.Mpris2Model { id: media }
    readonly property var player: media.currentPlayer
    readonly property bool mediaAvailable: !!player
    readonly property bool mediaPlaying: mediaAvailable && player.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property bool mediaPaused: mediaAvailable && player.playbackStatus === Mpris.PlaybackStatus.Paused
    readonly property string mediaTitle: mediaAvailable ? (player.track || "") : ""
    readonly property string mediaArtist: mediaAvailable ? (player.artist || player.identity || "") : ""
    readonly property string mediaArtUrl: mediaAvailable ? (player.artUrl || "") : ""
    readonly property bool mediaCanPrevious: mediaAvailable && player.canControl !== false && player.canGoPrevious === true
    readonly property bool mediaCanNext: mediaAvailable && player.canControl !== false && player.canGoNext === true
    readonly property bool mediaCanPlayPause: mediaAvailable && player.canControl !== false
        && (mediaPlaying ? player.canPause === true : player.canPlay === true)
    readonly property string mediaStatusText: !mediaAvailable
        ? "No player"
        : (mediaPlaying
            ? "Playing"
            : (mediaPaused
                ? "Paused"
                : (player.playbackStatus === Mpris.PlaybackStatus.Stopped ? "Stopped" : "Idle")))

    PlasmaNM.EnabledConnections { id: nmEnabled }
    PlasmaNM.AvailableDevices { id: nmDevices }
    PlasmaNM.Handler { id: nmHandler }

    readonly property bool wifiAvailable: nmDevices.wirelessDeviceAvailable && nmEnabled.wirelessHwEnabled
    readonly property bool wifiEnabled: wifiAvailable && nmEnabled.networkingEnabled && nmEnabled.wirelessEnabled
    readonly property string wifiStateText: !nmDevices.wirelessDeviceAvailable
        ? "No adapter"
        : (!nmEnabled.wirelessHwEnabled
            ? "Hardware off"
            : (!nmEnabled.networkingEnabled
                ? "Networking off"
                : (nmEnabled.wirelessEnabled ? "On" : "Off")))

    // Manager.initialized has no notify signal, so mirror init state reactively.
    property bool bluetoothInitialized: false
    property bool bluetoothInitFailed: false
    readonly property bool bluetoothLoading: !bluetoothInitialized && !bluetoothInitFailed
    readonly property bool bluetoothAvailable: bluetoothInitialized
        && !bluetoothInitFailed
        && BluezQt.Manager.bluetoothOperational
        && !!BluezQt.Manager.usableAdapter
    readonly property bool bluetoothEnabled: bluetoothAvailable && !BluezQt.Manager.bluetoothBlocked
    readonly property string bluetoothStateText: bluetoothLoading
        ? "Checking…"
        : (bluetoothAvailable ? (bluetoothEnabled ? "On" : "Off") : "Unavailable")

    Connections {
        target: BluezQt.Manager
        function onInitFinished() {
            root.bluetoothInitialized = true
            root.bluetoothInitFailed = false
        }
        function onInitError(errorText) {
            root.bluetoothInitialized = true
            root.bluetoothInitFailed = true
        }
    }

    // Session state and one-shot CLI actions (queried on open or user action only)
    property string activeTheme: ""
    property string activePerf: ""
    property bool focusMode: false
    property bool gamingMode: false
    property bool stateLoaded: false
    property bool stateLoading: false
    property bool stateAvailable: true
    property string actionBusy: ""
    property string actionTarget: ""
    property bool actionConfirming: false
    property string actionError: ""

    // Audio state
    property int volumePercent: 0
    property bool volumeMuted: false
    property string audioState: "loading"
    property string audioError: ""
    readonly property bool audioAvailable: audioState === "available"
    property int volumeConfirmedPercent: 0
    property bool volumeConfirmedMuted: false
    property int pendingVolumeWrite: 0

    // Brightness state
    property int brightnessPercent: 50
    property int brightnessMax: 10000
    property string brightnessState: "loading"
    property string brightnessError: ""
    readonly property bool brightnessAvailable: brightnessState === "available"
    property int brightnessConfirmedPercent: 50
    property int pendingBrightnessWrite: 50

    // Battery state
    property int batteryPercent: -1
    property string batteryStatus: ""
    property string batteryState: "loading"

    readonly property string cli: '"$HOME/.local/bin/nabil-os"'

    // Request sequencing prevents late async replies from overwriting newer user input.
    property int requestCounter: 0
    property int volumeReadToken: 0
    property int volumeWriteToken: 0
    property int muteWriteToken: 0
    property int brightnessReadToken: 0
    property int brightnessWriteToken: 0
    property int stateReadToken: 0
    property int batteryReadToken: 0
    property int actionWriteToken: 0

    Binding {
        target: EmberTokens
        property: "resourceMode"
        value: root.activePerf === "low" ? "low" : ""
    }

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
                        const pct = Math.min(100, Math.round(parseFloat(m[1]) * 100))
                        root.volumePercent = pct
                        root.volumeConfirmedPercent = pct
                        root.volumeMuted = out.indexOf("MUTED") !== -1
                        root.volumeConfirmedMuted = root.volumeMuted
                        root.audioState = "available"
                        if (root.audioError !== "Audio failed") root.audioError = ""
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
            } else if (sourceName.indexOf("wpctl set-volume") !== -1) {
                if (token === root.volumeWriteToken) {
                    if (code === 0) {
                        root.volumeConfirmedPercent = root.pendingVolumeWrite
                        if (root.audioError === "Audio failed") root.audioError = ""
                    } else {
                        root.audioError = "Audio failed"
                        root.volumePercent = root.volumeConfirmedPercent
                        root.refreshAudio(false)
                    }
                }
            } else if (sourceName.indexOf("wpctl set-mute") !== -1) {
                if (token === root.muteWriteToken) {
                    if (code === 0) {
                        root.volumeConfirmedMuted = root.volumeMuted
                        if (root.audioError === "Audio failed") root.audioError = ""
                    } else {
                        root.audioError = "Audio failed"
                        root.volumeMuted = root.volumeConfirmedMuted
                        root.refreshAudio(false)
                    }
                }
            } else if (sourceName.indexOf("BrightnessControl") !== -1 && sourceName.indexOf("setBrightness") === -1) {
                if (token === root.brightnessReadToken) {
                    if (out.indexOf("__NABIL_NO_QDBUS__") !== -1) {
                        root.brightnessState = "unavailable"
                        root.brightnessError = "qdbus6 missing"
                    } else if (out.indexOf("__NABIL_NO_BACKLIGHT__") !== -1) {
                        root.brightnessState = "unavailable"
                        root.brightnessError = "No backlight"
                    } else {
                        const parts = code === 0 ? out.split("|") : []
                        if (parts.length >= 2) {
                            const cur = parseInt(parts[0])
                            const mx = parseInt(parts[1])
                            if (Number.isFinite(cur) && Number.isFinite(mx) && mx > 0) {
                                const pct = Math.max(1, Math.min(100, Math.round((cur * 100) / mx)))
                                root.brightnessMax = mx
                                root.brightnessPercent = pct
                                root.brightnessConfirmedPercent = pct
                                root.brightnessState = "available"
                                if (root.brightnessError !== "Brightness failed") root.brightnessError = ""
                            } else {
                                root.brightnessState = "unavailable"
                                root.brightnessError = "Unavailable"
                            }
                        } else {
                            root.brightnessState = "unavailable"
                            root.brightnessError = err !== "" ? "Brightness query failed" : "Unavailable"
                        }
                    }
                }
            } else if (sourceName.indexOf("setBrightness") !== -1) {
                if (token === root.brightnessWriteToken) {
                    if (code === 0) {
                        root.brightnessConfirmedPercent = root.pendingBrightnessWrite
                        if (root.brightnessError === "Brightness failed") root.brightnessError = ""
                    } else {
                        root.brightnessError = "Brightness failed"
                        root.brightnessPercent = root.brightnessConfirmedPercent
                        root.refreshBrightness(false)
                    }
                }
            } else if (sourceName.indexOf("power_supply") !== -1) {
                if (token === root.batteryReadToken) {
                    const parts = code === 0 ? out.split("|") : []
                    if (parts.length >= 2) {
                        const pct = parseInt(parts[0])
                        if (Number.isFinite(pct)) {
                            root.batteryPercent = Math.max(0, Math.min(100, pct))
                            root.batteryStatus = parts[1] || ""
                            root.batteryState = "available"
                        } else {
                            root.batteryPercent = -1
                            root.batteryStatus = ""
                            root.batteryState = "unavailable"
                        }
                    } else {
                        root.batteryPercent = -1
                        root.batteryStatus = ""
                        root.batteryState = "unavailable"
                    }
                }
            } else if (sourceName.indexOf("ui-state") !== -1) {
                if (token === root.stateReadToken) {
                    root.stateLoading = false
                    let confirmed = false
                    if (code === 0) {
                        const state = out.split("\n")
                        if (state.length >= 2) {
                            const theme = state[0] || ""
                            const perf = state[1] || ""
                            root.activeTheme = ["ember", "nordic", "minimal", "ice"].indexOf(theme) !== -1 ? theme : ""
                            root.activePerf = (perf === "balanced" || perf === "low") ? perf : ""
                            root.focusMode = state[2] === "on"
                            root.gamingMode = state[3] === "on"
                            root.stateLoaded = true
                            root.stateAvailable = true
                            confirmed = true
                        } else {
                            root.stateAvailable = root.stateLoaded
                        }
                    } else {
                        root.stateAvailable = root.stateLoaded
                    }
                    if (root.actionConfirming) {
                        if (!confirmed && root.actionError === "")
                            root.actionError = "Could not confirm setting"
                        else if (confirmed)
                            root.actionError = ""
                        root.actionBusy = ""
                        root.actionTarget = ""
                        root.actionConfirming = false
                    } else if (!confirmed && !root.stateLoaded && root.actionError === "") {
                        root.actionError = "Could not read session state"
                    }
                }
            } else if (root.actionBusy !== "" && token === root.actionWriteToken
                       && (sourceName.indexOf(" theme ") !== -1
                           || sourceName.indexOf(" perf ") !== -1
                           || sourceName.indexOf(" focus ") !== -1
                           || sourceName.indexOf(" gaming ") !== -1)) {
                if (code === 0) {
                    root.actionConfirming = true
                    root.refreshUiState()
                } else {
                    root.actionBusy = ""
                    root.actionTarget = ""
                    root.actionConfirming = false
                    root.actionError = err !== "" ? err : (out !== "" ? out : "Could not apply setting")
                    root.refreshUiState()
                }
            }
            disconnectSource(sourceName)
        }

        function run(cmd) { connectSource(cmd) }
    }

    function refreshUiState() {
        const token = nextToken()
        root.stateReadToken = token
        if (!root.stateLoaded) root.stateLoading = true
        cmdRunner.run(withToken(root.cli + " ui-state", token))
    }

    function refreshAudio(showLoading) {
        const token = nextToken()
        root.volumeReadToken = token
        if (showLoading && root.audioState !== "available") root.audioState = "loading"
        cmdRunner.run(withToken("if ! command -v wpctl >/dev/null 2>&1; then printf '__NABIL_NO_WPCTL__'; else timeout 3 wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || printf '__NABIL_NO_AUDIO__'; fi", token))
    }

    function refreshBrightness(showLoading) {
        const token = nextToken()
        root.brightnessReadToken = token
        if (showLoading && root.brightnessState !== "available") root.brightnessState = "loading"
        cmdRunner.run(withToken("if ! command -v qdbus6 >/dev/null 2>&1; then printf '__NABIL_NO_QDBUS__'; else b=$(timeout 3 qdbus6 org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/BrightnessControl brightness 2>/dev/null); m=$(timeout 3 qdbus6 org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/BrightnessControl brightnessMax 2>/dev/null); if [ -n \"$b\" ] && [ -n \"$m\" ] && [ \"$m\" -gt 0 ] 2>/dev/null; then printf '%s|%s' \"$b\" \"$m\"; else printf '__NABIL_NO_BACKLIGHT__'; fi; fi", token))
    }

    function refreshBattery() {
        const token = nextToken()
        root.batteryReadToken = token
        if (root.batteryPercent < 0) root.batteryState = "loading"
        cmdRunner.run(withToken("b=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -n1); if [ -n \"$b\" ]; then printf '%s|%s' \"$(cat \"$b/capacity\")\" \"$(cat \"$b/status\")\"; else exit 1; fi", token))
    }

    function refreshOnOpen() {
        root.actionError = ""
        root.audioError = ""
        root.brightnessError = ""
        root.refreshUiState()
        root.refreshAudio(true)
        root.refreshBrightness(true)
        root.refreshBattery()
    }

    function applyVolume() {
        if (!root.audioAvailable) return
        const value = Math.max(0, Math.min(100, Math.round(root.volumePercent)))
        const token = nextToken()
        root.volumeWriteToken = token
        root.pendingVolumeWrite = value
        root.audioError = ""
        cmdRunner.run(withToken("timeout 3 wpctl set-volume @DEFAULT_AUDIO_SINK@ " + (value / 100.0).toFixed(2), token))
    }

    function toggleMute() {
        if (!root.audioAvailable) return
        root.volumeReadToken = nextToken()
        root.volumeMuted = !root.volumeMuted
        const token = nextToken()
        root.muteWriteToken = token
        root.audioError = ""
        cmdRunner.run(withToken("timeout 3 wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", token))
    }

    function applyBrightness() {
        if (!root.brightnessAvailable) return
        const value = Math.max(5, Math.min(100, Math.round(root.brightnessPercent)))
        const rawVal = Math.round((value * root.brightnessMax) / 100)
        const token = nextToken()
        root.brightnessWriteToken = token
        root.pendingBrightnessWrite = value
        root.brightnessError = ""
        cmdRunner.run(withToken("timeout 3 qdbus6 org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/BrightnessControl setBrightness " + rawVal, token))
    }

    function runStateAction(kind, target, command) {
        if (root.actionBusy !== "" || root.stateLoading || !root.stateAvailable) return
        root.actionBusy = kind
        root.actionTarget = target
        root.actionConfirming = false
        root.actionError = ""
        const token = nextToken()
        root.actionWriteToken = token
        cmdRunner.run(withToken(root.cli + " " + command, token))
    }

    function selectTheme(id) {
        if (root.stateLoading || !root.stateAvailable) return
        if (["ember", "nordic", "minimal", "ice"].indexOf(id) === -1) return
        root.runStateAction("theme", id, "theme " + id)
    }

    function selectPerf(mode) {
        if (root.stateLoading || !root.stateAvailable) return
        if (root.gamingMode || (mode !== "balanced" && mode !== "low")) return
        root.runStateAction("perf", mode, "perf " + mode)
    }

    function setFocus(enabled) {
        if (!root.stateAvailable || root.stateLoading) return
        const target = enabled ? "on" : "off"
        root.runStateAction("focus", target, "focus " + target)
    }

    function setGaming(enabled) {
        if (!root.stateAvailable || root.stateLoading) return
        const target = enabled ? "on" : "off"
        root.runStateAction("gaming", target, "gaming " + target)
    }

    function setWifi(enabled) {
        if (!root.wifiAvailable) return
        if (enabled) {
            if (!nmEnabled.networkingEnabled) nmHandler.enableNetworking(true)
            if (!nmEnabled.wirelessEnabled) nmHandler.enableWireless(true)
        } else if (nmEnabled.wirelessEnabled) {
            nmHandler.enableWireless(false)
        }
    }

    function setBluetooth(enabled) {
        if (!root.bluetoothAvailable) return
        BluezQt.Manager.bluetoothBlocked = !enabled
    }

    function mediaPrevious() {
        if (root.mediaCanPrevious) root.player.Previous()
    }

    function mediaPlayPause() {
        if (root.mediaCanPlayPause) root.player.PlayPause()
    }

    function mediaNext() {
        if (root.mediaCanNext) root.player.Next()
    }

    onExpandedChanged: if (expanded) refreshOnOpen()
    Component.onCompleted: {
        root.bluetoothInitialized = BluezQt.Manager.initialized
        if (expanded) refreshOnOpen()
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

        GlassSurface {
            anchors.centerIn: parent
            width: 32
            height: Math.min(parent.height - 6, 30)
            level: 1
            radius: height / 2
            interactive: true
            selected: root.expanded
            showSpecular: !EmberTokens.lowResource
            accessibleName: "Open Control Center"
            onClicked: root.expanded = !root.expanded

            Kirigami.Icon {
                anchors.centerIn: parent
                width: 14
                height: 14
                source: "configure-toolbars"
                color: EmberTokens.textPrimary
                isMask: true
            }
        }
    }

    fullRepresentation: ControlCenterPanel {
        active: root.expanded
        opacity: root.expanded ? 1 : 0
        Behavior on opacity {
            enabled: EmberTokens.animNormal > 0 && root.visible
            NumberAnimation { duration: EmberTokens.animNormal }
        }

        activeTheme: root.activeTheme
        activePerf: root.activePerf
        stateLoading: root.stateLoading
        stateAvailable: root.stateAvailable
        actionBusy: root.actionBusy
        actionTarget: root.actionTarget
        actionError: root.actionError

        wifiAvailable: root.wifiAvailable
        wifiEnabled: root.wifiEnabled
        wifiStateText: root.wifiStateText
        bluetoothAvailable: root.bluetoothAvailable
        bluetoothLoading: root.bluetoothLoading
        bluetoothEnabled: root.bluetoothEnabled
        bluetoothStateText: root.bluetoothStateText
        focusMode: root.focusMode
        gamingMode: root.gamingMode

        volumePercent: root.volumePercent
        volumeMuted: root.volumeMuted
        audioState: root.audioState
        audioError: root.audioError
        brightnessPercent: root.brightnessPercent
        brightnessState: root.brightnessState
        brightnessError: root.brightnessError

        mediaAvailable: root.mediaAvailable
        mediaPlaying: root.mediaPlaying
        mediaPaused: root.mediaPaused
        mediaTitle: root.mediaTitle
        mediaArtist: root.mediaArtist
        mediaArtUrl: root.mediaArtUrl
        mediaStatusText: root.mediaStatusText
        mediaCanPrevious: root.mediaCanPrevious
        mediaCanPlayPause: root.mediaCanPlayPause
        mediaCanNext: root.mediaCanNext

        batteryPercent: root.batteryPercent
        batteryStatus: root.batteryStatus
        batteryState: root.batteryState

        onWifiToggled: (enabled) => root.setWifi(enabled)
        onBluetoothToggled: (enabled) => root.setBluetooth(enabled)
        onFocusToggled: (enabled) => root.setFocus(enabled)
        onGamingToggled: (enabled) => root.setGaming(enabled)
        onVolumeMoved: (percent) => {
            if (!root.audioAvailable) return
            root.volumeReadToken = root.nextToken()
            root.volumePercent = Math.max(0, Math.min(100, percent))
            volumeDebounce.restart()
        }
        onVolumeReleased: {
            if (volumeDebounce.running) {
                volumeDebounce.stop()
                root.applyVolume()
            }
        }
        onMuteToggled: root.toggleMute()
        onBrightnessMoved: (percent) => {
            if (!root.brightnessAvailable) return
            root.brightnessReadToken = root.nextToken()
            root.brightnessPercent = Math.max(5, Math.min(100, percent))
            brightnessDebounce.restart()
        }
        onBrightnessReleased: {
            if (brightnessDebounce.running) {
                brightnessDebounce.stop()
                root.applyBrightness()
            }
        }
        onThemeSelected: (themeId) => root.selectTheme(themeId)
        onPerfSelected: (perfId) => root.selectPerf(perfId)
        onMediaPrevious: root.mediaPrevious()
        onMediaPlayPause: root.mediaPlayPause()
        onMediaNext: root.mediaNext()
        onOpenEmberSettings: cmdRunner.run(root.cli + " settings")
        onOpenSystemSettings: {
            root.expanded = false
            cmdRunner.run("systemsettings")
        }
        onLockSession: {
            root.expanded = false
            cmdRunner.run("loginctl lock-session")
        }
    }
}
