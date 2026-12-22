pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../qml/NabilEmber"
import "../qml/NabilControlCenter"

// Isolated Control Center preview. All state in this file is mock data owned by
// the preview; production hardware state lives only in the Plasmoid controller.
ColumnLayout {
    id: preview

    property string previewTheme: "ember"
    property bool lowResourceMode: false
    property string scenario: "normal"
    property bool showControls: true
    property int panelWidth: 392
    property int panelHeight: 0
    property string lastAction: ""

    signal themeRequested(string id)
    signal lowResourceRequested(bool low)
    signal scenarioRequested(string id)
    signal panelWidthRequested(int width)

    property bool previewReady: false

    readonly property var scenarioOptions: [
        { id: "normal", label: "Normal" },
        { id: "no-audio", label: "No audio" },
        { id: "no-brightness", label: "No brightness" },
        { id: "no-media", label: "No media" },
        { id: "loading", label: "Loading" },
        { id: "failures", label: "Failures" },
        { id: "no-hardware", label: "No hardware" }
    ]
    readonly property var themeOptions: [
        { id: "ember", label: "Ember" },
        { id: "nordic", label: "Nordic" },
        { id: "minimal", label: "Minimal" },
        { id: "ice", label: "Ice" }
    ]
    readonly property string previewArtUrl: Qt.resolvedUrl("preview-art.svg")
    readonly property var mockTracks: [
        { title: "Ember Afterglow", artist: "Nabil", art: previewArtUrl },
        { title: "Glass Horizon", artist: "Nabil", art: previewArtUrl },
        { title: "Night Shift", artist: "Nabil", art: "" }
    ]

    readonly property string mockActiveTheme: scenario === "loading" ? "" : previewTheme
    readonly property string mockActivePerf: scenario === "loading"
        ? ""
        : (lowResourceMode ? "low" : "balanced")

    // Mock state shown by the preview panel.
    property bool stateLoading: false
    property bool stateAvailable: true
    property string actionBusy: ""
    property string actionTarget: ""
    property string actionError: ""

    property bool wifiAvailable: true
    property bool wifiLoading: false
    property bool wifiEnabled: true
    property string wifiStateText: "On"

    property bool bluetoothAvailable: true
    property bool bluetoothLoading: false
    property bool bluetoothEnabled: true
    property string bluetoothStateText: "On"

    property bool focusMode: false
    property bool gamingMode: false
    property bool lowBeforeGaming: false

    property int volumePercent: 62
    property bool volumeMuted: false
    property string audioState: "available"
    property string audioError: ""

    property int brightnessPercent: 70
    property string brightnessState: "available"
    property string brightnessError: ""

    property bool mediaAvailable: true
    property bool mediaPlaying: true
    property bool mediaPaused: false
    property string mediaTitle: "Ember Afterglow"
    property string mediaArtist: "Nabil"
    property string mediaArtUrl: previewArtUrl
    property string mediaStatusText: "Playing"
    property bool mediaCanPrevious: true
    property bool mediaCanPlayPause: true
    property bool mediaCanNext: true
    property int mockTrackIndex: 0

    property int batteryPercent: 78
    property string batteryStatus: "Discharging"
    property string batteryState: "available"

    spacing: EmberTokens.spaceLg

    function applyScenario(id) {
        preview.lastAction = ""
        preview.mockTrackIndex = 0

        // Shared normal defaults
        preview.stateLoading = false
        preview.stateAvailable = true
        preview.actionBusy = ""
        preview.actionTarget = ""
        preview.actionError = ""

        preview.wifiAvailable = true
        preview.wifiLoading = false
        preview.wifiEnabled = true
        preview.wifiStateText = "On"

        preview.bluetoothAvailable = true
        preview.bluetoothLoading = false
        preview.bluetoothEnabled = true
        preview.bluetoothStateText = "On"

        preview.focusMode = false
        preview.gamingMode = false
        preview.lowBeforeGaming = false

        preview.volumePercent = 62
        preview.volumeMuted = false
        preview.audioState = "available"
        preview.audioError = ""

        preview.brightnessPercent = 70
        preview.brightnessState = "available"
        preview.brightnessError = ""

        preview.mediaAvailable = true
        preview.mediaPlaying = true
        preview.mediaPaused = false
        preview.mediaTitle = preview.mockTracks[0].title
        preview.mediaArtist = preview.mockTracks[0].artist
        preview.mediaArtUrl = preview.mockTracks[0].art
        preview.mediaStatusText = "Playing"
        preview.mediaCanPrevious = true
        preview.mediaCanPlayPause = true
        preview.mediaCanNext = true

        preview.batteryPercent = 78
        preview.batteryStatus = "Discharging"
        preview.batteryState = "available"

        if (id === "no-audio") {
            preview.volumePercent = 0
            preview.volumeMuted = true
            preview.audioState = "unavailable"
            preview.audioError = "No audio device"
        } else if (id === "no-brightness") {
            preview.brightnessState = "unavailable"
            preview.brightnessError = "No backlight"
        } else if (id === "no-media") {
            preview.mediaAvailable = false
            preview.mediaPlaying = false
            preview.mediaPaused = false
            preview.mediaTitle = ""
            preview.mediaArtist = ""
            preview.mediaArtUrl = ""
            preview.mediaStatusText = ""
            preview.mediaCanPrevious = false
            preview.mediaCanPlayPause = false
            preview.mediaCanNext = false
        } else if (id === "loading") {
            preview.stateLoading = true
            preview.wifiEnabled = false
            preview.wifiLoading = true
            preview.wifiStateText = "Checking…"
            preview.bluetoothEnabled = false
            preview.bluetoothLoading = true
            preview.bluetoothStateText = "Checking…"
            preview.volumePercent = 0
            preview.volumeMuted = false
            preview.audioState = "loading"
            preview.brightnessPercent = 50
            preview.brightnessState = "loading"
            preview.mediaAvailable = false
            preview.mediaPlaying = false
            preview.mediaPaused = false
            preview.mediaTitle = ""
            preview.mediaArtist = ""
            preview.mediaArtUrl = ""
            preview.mediaStatusText = ""
            preview.mediaCanPrevious = false
            preview.mediaCanPlayPause = false
            preview.mediaCanNext = false
            preview.batteryPercent = -1
            preview.batteryStatus = ""
            preview.batteryState = "loading"
        } else if (id === "failures") {
            preview.actionError = "Could not apply setting. Previous state kept."
            preview.volumePercent = 48
            preview.audioError = "Audio failed"
            preview.brightnessPercent = 60
            preview.brightnessError = "Brightness failed"
        } else if (id === "no-hardware") {
            preview.wifiAvailable = false
            preview.wifiEnabled = false
            preview.wifiStateText = "No adapter"
            preview.bluetoothAvailable = false
            preview.bluetoothEnabled = false
            preview.bluetoothStateText = "Unavailable"
        }
    }

    function setMockTrack(index) {
        const count = preview.mockTracks.length
        preview.mockTrackIndex = ((index % count) + count) % count
        const track = preview.mockTracks[preview.mockTrackIndex]
        preview.mediaTitle = track.title
        preview.mediaArtist = track.artist
        preview.mediaArtUrl = track.art
        preview.mediaStatusText = preview.mediaPlaying
            ? "Playing"
            : (preview.mediaPaused ? "Paused" : "Stopped")
    }

    onScenarioChanged: if (preview.previewReady) applyScenario(scenario)
    Component.onCompleted: {
        preview.previewReady = true
        applyScenario(scenario)
    }

    GlassCard {
        visible: preview.showControls
        Layout.fillWidth: true
        implicitHeight: controls.implicitHeight + EmberTokens.cardPadding * 2

        ColumnLayout {
            id: controls
            anchors.fill: parent
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Control Center Preview"
                caption: "Mock state only"
                titleSize: EmberTokens.typeTitle
            }

            Text {
                Layout.fillWidth: true
                text: "Preview scenarios are isolated from the live Plasmoid and never touch audio, brightness, network or session settings."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            GridLayout {
                Layout.fillWidth: true
                columns: preview.width < 420 ? 2 : (preview.width < 760 ? 4 : 7)
                columnSpacing: EmberTokens.spaceSm
                rowSpacing: EmberTokens.spaceSm

                Repeater {
                    model: preview.scenarioOptions
                    GlassButton {
                        required property var modelData
                        Layout.fillWidth: true
                        text: modelData.label
                        accessibleName: "Preview scenario " + modelData.label
                        compact: true
                        active: preview.scenario === modelData.id
                        onClicked: preview.scenarioRequested(modelData.id)
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: preview.width < 420 ? 2 : (preview.width < 760 ? 3 : 6)
                columnSpacing: EmberTokens.spaceSm
                rowSpacing: EmberTokens.spaceSm

                Repeater {
                    model: preview.themeOptions
                    GlassButton {
                        required property var modelData
                        Layout.fillWidth: true
                        text: modelData.label
                        accessibleName: "Preview theme " + modelData.label
                        compact: true
                        active: preview.previewTheme === modelData.id
                        onClicked: preview.themeRequested(modelData.id)
                    }
                }

                GlassButton {
                    Layout.fillWidth: true
                    text: "Balanced"
                    accessibleName: "Preview balanced performance mode"
                    compact: true
                    active: !preview.lowResourceMode
                    onClicked: preview.lowResourceRequested(false)
                }

                GlassButton {
                    Layout.fillWidth: true
                    text: "Low resource"
                    accessibleName: "Preview low resource performance mode"
                    compact: true
                    active: preview.lowResourceMode
                    onClicked: preview.lowResourceRequested(true)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                Text {
                    text: "Panel width"
                    color: EmberTokens.textMuted
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeCaption
                    textFormat: Text.PlainText
                }

                GlassButton {
                    text: "Narrow"
                    accessibleName: "Preview narrow panel"
                    compact: true
                    active: preview.panelWidth < 340
                    onClicked: preview.panelWidthRequested(300)
                }

                GlassButton {
                    text: "Default"
                    accessibleName: "Preview default panel"
                    compact: true
                    active: preview.panelWidth >= 340 && preview.panelWidth < 420
                    onClicked: preview.panelWidthRequested(392)
                }

                GlassButton {
                    text: "Wide"
                    accessibleName: "Preview wide panel"
                    compact: true
                    active: preview.panelWidth >= 420
                    onClicked: preview.panelWidthRequested(460)
                }

                Item { Layout.fillWidth: true }

                Text {
                    Layout.maximumWidth: Math.max(80, preview.width * 0.34)
                    visible: preview.lastAction !== ""
                    text: preview.lastAction
                    color: EmberTokens.textMuted
                    font.family: EmberTokens.fontMono
                    font.pixelSize: EmberTokens.typeCaption
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignRight
                    textFormat: Text.PlainText
                }
            }
        }
    }

    ControlCenterPanel {
        id: panel
        objectName: "controlCenterPanel"
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: preview.panelWidth
        Layout.minimumWidth: preview.panelWidth
        Layout.maximumWidth: preview.panelWidth
        Layout.preferredHeight: preview.panelHeight > 0 ? preview.panelHeight : panel.implicitHeight
        Layout.maximumHeight: preview.panelHeight > 0 ? preview.panelHeight : -1

        active: true
        activeTheme: preview.mockActiveTheme
        activePerf: preview.mockActivePerf
        stateLoading: preview.stateLoading
        stateAvailable: preview.stateAvailable
        actionBusy: preview.actionBusy
        actionTarget: preview.actionTarget
        actionError: preview.actionError

        wifiAvailable: preview.wifiAvailable
        wifiLoading: preview.wifiLoading
        wifiEnabled: preview.wifiEnabled
        wifiStateText: preview.wifiStateText
        bluetoothAvailable: preview.bluetoothAvailable
        bluetoothLoading: preview.bluetoothLoading
        bluetoothEnabled: preview.bluetoothEnabled
        bluetoothStateText: preview.bluetoothStateText
        focusMode: preview.focusMode
        gamingMode: preview.gamingMode

        volumePercent: preview.volumePercent
        volumeMuted: preview.volumeMuted
        audioState: preview.audioState
        audioError: preview.audioError
        brightnessPercent: preview.brightnessPercent
        brightnessState: preview.brightnessState
        brightnessError: preview.brightnessError

        mediaAvailable: preview.mediaAvailable
        mediaPlaying: preview.mediaPlaying
        mediaPaused: preview.mediaPaused
        mediaTitle: preview.mediaTitle
        mediaArtist: preview.mediaArtist
        mediaArtUrl: preview.mediaArtUrl
        mediaStatusText: preview.mediaStatusText
        mediaCanPrevious: preview.mediaCanPrevious
        mediaCanPlayPause: preview.mediaCanPlayPause
        mediaCanNext: preview.mediaCanNext

        batteryPercent: preview.batteryPercent
        batteryStatus: preview.batteryStatus
        batteryState: preview.batteryState

        onWifiToggled: (enabled) => {
            if (!preview.wifiAvailable || preview.wifiLoading) return
            preview.wifiEnabled = enabled
            preview.wifiStateText = enabled ? "On" : "Off"
        }
        onBluetoothToggled: (enabled) => {
            if (!preview.bluetoothAvailable || preview.bluetoothLoading) return
            preview.bluetoothEnabled = enabled
            preview.bluetoothStateText = enabled ? "On" : "Off"
        }
        onFocusToggled: (enabled) => {
            preview.focusMode = enabled
            preview.lastAction = enabled ? "Focus mode on" : "Focus mode off"
        }
        onGamingToggled: (enabled) => {
            if (enabled) {
                preview.lowBeforeGaming = preview.lowResourceMode
                preview.gamingMode = true
                preview.lowResourceRequested(true)
            } else {
                preview.gamingMode = false
                preview.lowResourceRequested(preview.lowBeforeGaming)
            }
            preview.lastAction = enabled ? "Gaming mode on" : "Gaming mode off"
        }
        onVolumeMoved: (percent) => {
            if (preview.audioState !== "available") return
            preview.volumePercent = Math.max(0, Math.min(100, percent))
            preview.audioError = ""
        }
        onVolumeReleased: {}
        onMuteToggled: {
            if (preview.audioState !== "available") return
            preview.volumeMuted = !preview.volumeMuted
            preview.audioError = ""
        }
        onBrightnessMoved: (percent) => {
            if (preview.brightnessState !== "available") return
            preview.brightnessPercent = Math.max(5, Math.min(100, percent))
            preview.brightnessError = ""
        }
        onBrightnessReleased: {}
        onThemeSelected: (themeId) => {
            preview.themeRequested(themeId)
            preview.lastAction = "Theme " + themeId
        }
        onPerfSelected: (perfId) => {
            preview.lowResourceRequested(perfId === "low")
            preview.lastAction = perfId === "low" ? "Low resource" : "Balanced"
        }
        onMediaPrevious: {
            if (!preview.mediaCanPrevious) return
            preview.setMockTrack(preview.mockTrackIndex - 1)
            preview.lastAction = "Previous track"
        }
        onMediaPlayPause: {
            if (!preview.mediaCanPlayPause) return
            preview.mediaPlaying = !preview.mediaPlaying
            preview.mediaPaused = !preview.mediaPlaying
            preview.mediaStatusText = preview.mediaPlaying ? "Playing" : "Paused"
            preview.lastAction = preview.mediaPlaying ? "Play" : "Pause"
        }
        onMediaNext: {
            if (!preview.mediaCanNext) return
            preview.setMockTrack(preview.mockTrackIndex + 1)
            preview.lastAction = "Next track"
        }
        onOpenEmberSettings: preview.lastAction = "Open Ember Settings"
        onOpenSystemSettings: preview.lastAction = "Open System Settings"
        onLockSession: preview.lastAction = "Lock session"
    }
}
