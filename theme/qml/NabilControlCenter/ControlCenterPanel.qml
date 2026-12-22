pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../NabilEmber"

// Pure presentation for Ember Control Center v2. All hardware state and command
// execution live in the Plasmoid controller so this panel can also run with
// mock state in the standalone gallery preview.
GlassSurface {
    id: panel

    property bool active: true

    // Active session state
    property string activeTheme: ""
    property string activePerf: ""
    property bool stateLoading: false
    property bool stateAvailable: true
    property string actionBusy: ""
    property string actionTarget: ""
    property string actionError: ""

    // Quick settings
    property bool wifiAvailable: true
    property bool wifiLoading: false
    property bool wifiEnabled: false
    property string wifiStateText: ""
    property bool bluetoothAvailable: true
    property bool bluetoothLoading: false
    property bool bluetoothEnabled: false
    property string bluetoothStateText: ""
    property bool focusMode: false
    property bool gamingMode: false

    // Audio
    property int volumePercent: 0
    property bool volumeMuted: false
    property string audioState: "loading"
    property string audioError: ""

    // Brightness
    property int brightnessPercent: 50
    property string brightnessState: "loading"
    property string brightnessError: ""

    // Media
    property bool mediaAvailable: false
    property bool mediaPlaying: false
    property bool mediaPaused: false
    property string mediaTitle: ""
    property string mediaArtist: ""
    property string mediaArtUrl: ""
    property string mediaStatusText: ""
    property bool mediaCanPrevious: false
    property bool mediaCanPlayPause: false
    property bool mediaCanNext: false

    // Battery
    property int batteryPercent: -1
    property string batteryStatus: ""
    property string batteryState: "loading"

    signal wifiToggled(bool enabled)
    signal bluetoothToggled(bool enabled)
    signal focusToggled(bool enabled)
    signal gamingToggled(bool enabled)
    signal volumeMoved(int percent)
    signal volumeReleased()
    signal muteToggled()
    signal brightnessMoved(int percent)
    signal brightnessReleased()
    signal themeSelected(string themeId)
    signal perfSelected(string perfId)
    signal mediaPrevious()
    signal mediaPlayPause()
    signal mediaNext()
    signal openEmberSettings()
    signal openSystemSettings()
    signal lockSession()

    readonly property bool audioAvailable: audioState === "available"
    readonly property bool brightnessAvailable: brightnessState === "available"
    readonly property bool focusPending: actionBusy === "focus"
    readonly property bool gamingPending: actionBusy === "gaming"
    readonly property bool actionLocked: actionBusy !== ""

    function themeLabel(id) {
        switch (id) {
        case "ember": return "Ember"
        case "nordic": return "Nordic"
        case "minimal": return "Minimal"
        case "ice": return "Ice"
        default: return id
        }
    }

    readonly property string activeThemeLabel: activeTheme !== ""
        ? themeLabel(activeTheme)
        : (stateLoading ? "Loading…" : "Unavailable")

    readonly property string performanceCaption: actionBusy === "perf"
        ? "Applying…"
        : (gamingMode
            ? "Managed by Gaming"
            : (activePerf === "low"
                ? "Low resource active"
                : (activePerf === "balanced"
                    ? "Balanced active"
                    : (stateLoading ? "Loading…" : "Unavailable"))))

    readonly property string volumeIconName: !audioAvailable || volumeMuted || volumePercent <= 0
        ? "audio-volume-muted"
        : (volumePercent < 34
            ? "audio-volume-low"
            : (volumePercent < 67 ? "audio-volume-medium" : "audio-volume-high"))

    readonly property string audioStatusText: audioState === "loading"
        ? "Loading…"
        : (audioState === "unavailable"
            ? (audioError || "Unavailable")
            : (audioError !== "" ? audioError : volumePercent + "%"))

    readonly property string brightnessStatusText: brightnessState === "loading"
        ? "Loading…"
        : (brightnessState === "unavailable"
            ? (brightnessError || "Unavailable")
            : (brightnessError !== "" ? brightnessError : brightnessPercent + "%"))

    readonly property bool batteryAvailable: batteryState === "available" && batteryPercent >= 0
    readonly property string batteryText: batteryState === "loading"
        ? "Battery…"
        : (batteryAvailable
            ? (batteryStatus === "Charging" ? "Charging " : "") + batteryPercent + "%"
            : "No battery")
    readonly property string batteryStatusKey: !batteryAvailable
        ? "neutral"
        : (batteryStatus === "Charging"
            ? "ok"
            : (batteryPercent <= 20 ? "danger" : "highlight"))
    readonly property string batteryAccessibleName: batteryState === "loading"
        ? "Battery status loading"
        : (batteryAvailable
            ? "Battery " + batteryPercent + "%" + (batteryStatus === "Charging" ? ", charging" : "")
            : "No battery")

    level: 2
    radius: EmberTokens.radiusMd
    showSpecular: !EmberTokens.lowResource
    clip: true

    Layout.minimumWidth: 240
    Layout.preferredWidth: 392
    Layout.minimumHeight: 360
    Layout.preferredHeight: implicitHeight

    implicitWidth: 392
    implicitHeight: Math.min(660, Math.max(360, content.implicitHeight + EmberTokens.popupPadding * 2))

    onActiveChanged: if (panel.active) flick.contentY = 0

    Flickable {
        id: flick

        anchors.fill: parent
        anchors.margins: EmberTokens.popupPadding
        contentWidth: width
        contentHeight: content.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height

        function ensureFocusedVisible() {
            const win = panel.Window.window
            if (!win || !win.activeFocusItem || flick.height <= 0)
                return
            let node = win.activeFocusItem
            let inside = false
            while (node) {
                if (node === content) {
                    inside = true
                    break
                }
                node = node.parent
            }
            if (!inside)
                return
            const p = win.activeFocusItem.mapToItem(content, 0, 0)
            const itemHeight = win.activeFocusItem.height || 0
            if (p.y < flick.contentY || p.y + itemHeight > flick.contentY + flick.height) {
                const maxY = Math.max(0, flick.contentHeight - flick.height)
                flick.contentY = Math.max(0, Math.min(maxY, p.y - EmberTokens.spaceSm))
            }
        }

        Connections {
            target: panel.Window.window
            function onActiveFocusItemChanged() { flick.ensureFocusedVisible() }
        }

        ColumnLayout {
            id: content

            width: flick.width
            spacing: EmberTokens.spaceSm

            // Compact header
            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                GlassSectionHeader {
                    Layout.fillWidth: true
                    text: "Control Center"
                    titleSize: EmberTokens.typeHeading
                }

                GlassStatusIndicator {
                    status: panel.activePerf === "low"
                        ? "warn"
                        : (panel.activeTheme !== "" ? "accent" : "neutral")
                    text: panel.activeThemeLabel
                    accessibleName: "Active theme " + panel.activeThemeLabel
                }
            }

            // Quick settings grid
            GridLayout {
                Layout.fillWidth: true
                columns: panel.width < 300 ? 1 : 2
                columnSpacing: EmberTokens.spaceSm
                rowSpacing: EmberTokens.spaceSm

                ControlCenterTile {
                    Layout.fillWidth: true
                    iconName: "network-wireless"
                    label: "Wi-Fi"
                    stateText: panel.wifiStateText
                    active: panel.wifiEnabled
                    loading: panel.wifiLoading
                    available: panel.wifiAvailable
                    onActivated: panel.wifiToggled(!panel.wifiEnabled)
                }

                ControlCenterTile {
                    Layout.fillWidth: true
                    iconName: "preferences-system-bluetooth"
                    label: "Bluetooth"
                    stateText: panel.bluetoothStateText
                    active: panel.bluetoothEnabled
                    loading: panel.bluetoothLoading
                    available: panel.bluetoothAvailable
                    onActivated: panel.bluetoothToggled(!panel.bluetoothEnabled)
                }

                ControlCenterTile {
                    Layout.fillWidth: true
                    iconName: "notifications-disabled"
                    label: "Focus Mode"
                    stateText: panel.focusPending
                        ? "Applying…"
                        : (panel.stateLoading
                            ? "Checking…"
                            : (!panel.stateAvailable ? "Unavailable" : (panel.focusMode ? "Active" : "Off")))
                    active: panel.focusMode
                    loading: panel.stateLoading || panel.focusPending
                    available: panel.stateAvailable && (!panel.actionLocked || panel.focusPending)
                    onActivated: panel.focusToggled(!panel.focusMode)
                }

                ControlCenterTile {
                    Layout.fillWidth: true
                    iconName: "input-gaming"
                    label: "Gaming Mode"
                    stateText: panel.gamingPending
                        ? "Applying…"
                        : (panel.stateLoading
                            ? "Checking…"
                            : (!panel.stateAvailable ? "Unavailable" : (panel.gamingMode ? "Active" : "Off")))
                    active: panel.gamingMode
                    loading: panel.stateLoading || panel.gamingPending
                    available: panel.stateAvailable && (!panel.actionLocked || panel.gamingPending)
                    onActivated: panel.gamingToggled(!panel.gamingMode)
                }
            }

            // Audio
            ColumnLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceXs

                RowLayout {
                    Layout.fillWidth: true
                    spacing: EmberTokens.spaceSm

                    Kirigami.Icon {
                        Layout.preferredWidth: 16
                        Layout.preferredHeight: 16
                        source: panel.volumeIconName
                        color: panel.audioAvailable ? EmberTokens.accent : EmberTokens.textMuted
                        isMask: true
                    }

                    Text {
                        Layout.fillWidth: true
                        text: panel.volumeMuted && panel.audioAvailable ? "Audio (Muted)" : "Audio"
                        color: panel.audioAvailable ? EmberTokens.textSecondary : EmberTokens.textMuted
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeTitle
                        font.weight: EmberTokens.weightMedium
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }

                    GlassButton {
                        text: panel.volumeMuted ? "Unmute" : "Mute"
                        accessibleName: panel.volumeMuted ? "Unmute audio" : "Mute audio"
                        compact: true
                        active: panel.volumeMuted
                        enabled: panel.audioAvailable
                        onClicked: panel.muteToggled()
                    }

                    Text {
                        Layout.maximumWidth: Math.min(124, Math.max(76, panel.width * 0.32))
                        text: panel.audioStatusText
                        color: panel.audioState === "available" && panel.audioError === ""
                            ? EmberTokens.orangeGlow
                            : (panel.audioState === "unavailable" || panel.audioError !== ""
                                ? EmberTokens.textDanger
                                : EmberTokens.textMuted)
                        font.family: EmberTokens.fontMono
                        font.pixelSize: EmberTokens.typeMetricCompact
                        font.weight: EmberTokens.weightDemiBold
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignRight
                        textFormat: Text.PlainText
                    }
                }

                GlassSlider {
                    id: volumeSlider
                    Layout.fillWidth: true
                    enabled: panel.audioAvailable
                    opacity: enabled ? 1 : 0.48
                    from: 0
                    to: 100
                    stepSize: 2
                    value: panel.volumePercent
                    Accessible.name: "Volume"
                    Accessible.description: panel.volumeMuted ? "Muted" : panel.volumePercent + "%"
                    onMoved: panel.volumeMoved(Math.round(value))
                    onPressedChanged: if (!pressed) panel.volumeReleased()
                }

                Connections {
                    target: panel
                    function onVolumePercentChanged() {
                        if (Math.abs(volumeSlider.value - panel.volumePercent) > 0.5)
                            volumeSlider.value = panel.volumePercent
                    }
                }
            }

            // Brightness
            ColumnLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceXs

                RowLayout {
                    Layout.fillWidth: true
                    spacing: EmberTokens.spaceSm

                    Kirigami.Icon {
                        Layout.preferredWidth: 16
                        Layout.preferredHeight: 16
                        source: panel.brightnessPercent >= 50 ? "brightness-high" : "brightness-low"
                        color: panel.brightnessAvailable ? EmberTokens.accent : EmberTokens.textMuted
                        isMask: true
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "Brightness"
                        color: panel.brightnessAvailable ? EmberTokens.textSecondary : EmberTokens.textMuted
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeTitle
                        font.weight: EmberTokens.weightMedium
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }

                    Text {
                        Layout.maximumWidth: Math.min(150, Math.max(96, panel.width * 0.44))
                        text: panel.brightnessStatusText
                        color: panel.brightnessState === "available" && panel.brightnessError === ""
                            ? EmberTokens.crimson
                            : (panel.brightnessState === "unavailable" || panel.brightnessError !== ""
                                ? EmberTokens.textDanger
                                : EmberTokens.textMuted)
                        font.family: EmberTokens.fontMono
                        font.pixelSize: EmberTokens.typeMetricCompact
                        font.weight: EmberTokens.weightDemiBold
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignRight
                        textFormat: Text.PlainText
                    }
                }

                GlassSlider {
                    id: brightnessSlider
                    Layout.fillWidth: true
                    enabled: panel.brightnessAvailable
                    opacity: enabled ? 1 : 0.48
                    from: 5
                    to: 100
                    stepSize: 5
                    value: panel.brightnessPercent
                    Accessible.name: "Brightness"
                    Accessible.description: panel.brightnessAvailable ? panel.brightnessPercent + "%" : "Unavailable"
                    onMoved: panel.brightnessMoved(Math.round(value))
                    onPressedChanged: if (!pressed) panel.brightnessReleased()
                }

                Connections {
                    target: panel
                    function onBrightnessPercentChanged() {
                        if (Math.abs(brightnessSlider.value - panel.brightnessPercent) > 0.5)
                            brightnessSlider.value = panel.brightnessPercent
                    }
                }
            }

            // Media card
            GlassCard {
                Layout.fillWidth: true
                Layout.preferredHeight: panel.width < 300 ? 100 : 70
                showSpecular: false
                rimColor: EmberTokens.borderSubtle

                Component {
                    id: transportControls

                    RowLayout {
                        spacing: EmberTokens.spaceXs

                        GlassIconButton {
                            iconName: "media-skip-backward"
                            accessibleName: "Previous track"
                            iconSize: EmberTokens.textSm
                            buttonSize: EmberTokens.controlHeightCompact
                            enabled: panel.mediaCanPrevious
                            onClicked: panel.mediaPrevious()
                        }

                        GlassIconButton {
                            iconName: panel.mediaPlaying ? "media-playback-pause" : "media-playback-start"
                            accessibleName: panel.mediaPlaying ? "Pause" : "Play"
                            active: panel.mediaPlaying
                            iconSize: EmberTokens.textSm
                            buttonSize: EmberTokens.controlHeightCompact
                            enabled: panel.mediaCanPlayPause
                            onClicked: panel.mediaPlayPause()
                        }

                        GlassIconButton {
                            iconName: "media-skip-forward"
                            accessibleName: "Next track"
                            iconSize: EmberTokens.textSm
                            buttonSize: EmberTokens.controlHeightCompact
                            enabled: panel.mediaCanNext
                            onClicked: panel.mediaNext()
                        }
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: EmberTokens.cardPadding
                    spacing: EmberTokens.spaceXs

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: EmberTokens.spaceSm

                        GlassSurface {
                            Layout.preferredWidth: 42
                            Layout.preferredHeight: 42
                            level: 3
                            radius: EmberTokens.radiusSm
                            showSpecular: false
                            rimColor: EmberTokens.borderSubtle

                            Image {
                                id: artwork

                                anchors.fill: parent
                                anchors.margins: EmberTokens.borderWidth
                                visible: status === Image.Ready && panel.active && panel.mediaArtUrl !== ""
                                source: panel.active && panel.mediaArtUrl !== "" ? panel.mediaArtUrl : ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: true
                                sourceSize.width: 84
                                sourceSize.height: 84
                            }

                            Kirigami.Icon {
                                anchors.centerIn: parent
                                visible: !artwork.visible
                                width: 18
                                height: 18
                                source: panel.mediaAvailable ? "audio-x-generic" : "media-optical"
                                color: panel.mediaAvailable ? EmberTokens.textSecondary : EmberTokens.textMuted
                                isMask: true
                            }
                        }

                        ColumnLayout {
                            id: mediaTextColumn
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: panel.mediaAvailable
                                    ? (panel.mediaTitle !== "" ? panel.mediaTitle : "Untitled")
                                    : "No active media"
                                color: panel.mediaAvailable ? EmberTokens.textPrimary : EmberTokens.textSecondary
                                font.family: EmberTokens.fontUi
                                font.pixelSize: EmberTokens.typeTitle
                                font.weight: EmberTokens.weightDemiBold
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                            }

                            Text {
                                Layout.fillWidth: true
                                text: panel.mediaAvailable
                                    ? (panel.mediaArtist !== "" ? panel.mediaArtist : "Unknown artist")
                                    : "Nothing playing"
                                color: EmberTokens.textMuted
                                font.family: EmberTokens.fontUi
                                font.pixelSize: EmberTokens.typeCaption
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                            }

                            GlassStatusIndicator {
                                Layout.fillWidth: true
                                maxTextWidth: Math.max(0, mediaTextColumn.width - EmberTokens.statusDotSize - EmberTokens.spaceXs)
                                status: panel.mediaPlaying
                                    ? "highlight"
                                    : (panel.mediaPaused ? "warn" : "neutral")
                                text: panel.mediaStatusText !== ""
                                    ? panel.mediaStatusText
                                    : (panel.mediaAvailable ? "Idle" : "No player")
                                accessibleName: "Media status " + (panel.mediaStatusText !== ""
                                    ? panel.mediaStatusText
                                    : (panel.mediaAvailable ? "Idle" : "No player"))
                            }
                        }

                        Loader {
                            active: panel.width >= 300
                            visible: active
                            Layout.alignment: Qt.AlignVCenter
                            sourceComponent: transportControls
                        }
                    }

                    Loader {
                        active: panel.width < 300
                        visible: active
                        Layout.alignment: Qt.AlignHCenter
                        sourceComponent: transportControls
                    }
                }
            }

            // Appearance
            ColumnLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceXs

                GlassSectionHeader {
                    Layout.fillWidth: true
                    text: "Appearance"
                    caption: panel.activeThemeLabel
                    titleSize: EmberTokens.typeTitle
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: panel.width < 260 ? 2 : 4
                    columnSpacing: EmberTokens.spaceSm
                    rowSpacing: EmberTokens.spaceSm

                    Repeater {
                        model: [
                            { id: "ember", label: "Ember" },
                            { id: "nordic", label: "Nordic" },
                            { id: "minimal", label: "Minimal" },
                            { id: "ice", label: "Ice" }
                        ]

                        ControlCenterThemeCard {
                            id: themeCard
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: 54
                            themeId: themeCard.modelData.id
                            label: themeCard.modelData.label
                            selected: panel.activeTheme === themeCard.modelData.id
                            pending: panel.actionBusy === "theme" && panel.actionTarget === themeCard.modelData.id
                            interactiveEnabled: panel.actionBusy === "" && panel.stateAvailable && !panel.stateLoading
                            onActivated: panel.themeSelected(themeCard.modelData.id)
                        }
                    }
                }
            }

            // Performance
            ColumnLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceXs

                GlassSectionHeader {
                    Layout.fillWidth: true
                    text: "Performance"
                    caption: panel.performanceCaption
                    titleSize: EmberTokens.typeTitle
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: EmberTokens.spaceSm

                    GlassButton {
                        Layout.fillWidth: true
                        text: "Balanced"
                        accessibleName: "Balanced performance mode" + (panel.activePerf === "balanced" ? ", active" : "")
                        compact: true
                        active: panel.activePerf === "balanced"
                        enabled: !panel.actionLocked && !panel.gamingMode && panel.stateAvailable && !panel.stateLoading
                        onClicked: panel.perfSelected("balanced")
                    }

                    GlassButton {
                        Layout.fillWidth: true
                        text: "Low resource"
                        accessibleName: "Low resource performance mode" + (panel.activePerf === "low" ? ", active" : "")
                        compact: true
                        active: panel.activePerf === "low"
                        enabled: !panel.actionLocked && !panel.gamingMode && panel.stateAvailable && !panel.stateLoading
                        onClicked: panel.perfSelected("low")
                    }
                }
            }

            // Battery and system status footer
            ColumnLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceXs

                GlassDivider { Layout.fillWidth: true }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: EmberTokens.spaceSm

                    GlassStatusIndicator {
                        status: panel.batteryStatusKey
                        text: panel.batteryText
                        accessibleName: panel.batteryAccessibleName
                    }

                    GlassProgressBar {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 5
                        visible: panel.batteryAvailable
                        value: panel.batteryPercent
                        accessibleName: "Battery level"
                        accentStart: EmberTokens.deepRed
                        accentEnd: panel.batteryStatus === "Charging"
                            ? EmberTokens.statusOk
                            : EmberTokens.orangeGlow
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: panel.actionError !== ""
                    text: panel.actionError
                    color: EmberTokens.textDanger
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeCaption
                    font.weight: EmberTokens.weightMedium
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    Accessible.role: Accessible.StaticText
                    Accessible.name: text
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: EmberTokens.spaceSm

                    GlassButton {
                        Layout.fillWidth: true
                        text: "Ember Settings"
                        accessibleName: "Open Ember Settings"
                        compact: true
                        onClicked: panel.openEmberSettings()
                    }

                    GlassIconButton {
                        iconName: "preferences-system"
                        accessibleName: "Open System Settings"
                        iconSize: EmberTokens.textSm
                        buttonSize: EmberTokens.controlHeightCompact
                        onClicked: panel.openSystemSettings()
                    }

                    GlassIconButton {
                        iconName: "system-lock-screen"
                        accessibleName: "Lock session"
                        iconSize: EmberTokens.textSm
                        buttonSize: EmberTokens.controlHeightCompact
                        onClicked: panel.lockSession()
                    }
                }
            }
        }
    }

    // Subtle scroll affordance when the panel is height-constrained.
    Rectangle {
        visible: flick.contentHeight > flick.height + 1
        width: 3
        height: Math.max(24, flick.height * flick.height / Math.max(1, flick.contentHeight))
        radius: width / 2
        color: EmberTokens.textMuted
        opacity: 0.45
        x: flick.x + flick.width - width + 4
        y: flick.y + (flick.height - height) * Math.max(0, Math.min(1,
            flick.contentY / Math.max(1, flick.contentHeight - flick.height)))
    }
}
