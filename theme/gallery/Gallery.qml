pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../qml/NabilEmber"

ApplicationWindow {
    id: gallery

    width: 1180
    height: 860
    minimumWidth: 900
    minimumHeight: 600
    visible: true
    title: "Nabil Ember — Liquid Glass Design System"
    color: EmberTokens.charcoal
    font.family: EmberTokens.fontUi

    readonly property bool smokeTest: Qt.application.arguments.indexOf("--smoke") !== -1
    property string previewScenario: "normal"
    property int previewPanelWidth: 392
    property string launcherScenario: "normal"
    property int launcherPanelWidth: 432
    property string settingsScenario: "normal"
    readonly property var themeOptions: [
        { id: "ember", label: "Ember" },
        { id: "ice", label: "Obsidian Ice" },
        { id: "nordic", label: "Nordic" },
        { id: "minimal", label: "Minimal" }
    ]

    function paletteColor(key) {
        const colors = {
            charcoal: EmberTokens.charcoal,
            deepRed: EmberTokens.deepRed,
            crimson: EmberTokens.crimson,
            orangeGlow: EmberTokens.orangeGlow,
            statusOk: EmberTokens.statusOk,
            statusWarn: EmberTokens.statusWarn,
            statusDanger: EmberTokens.statusDanger,
            surfaceLevel1: EmberTokens.surfaceLevel1,
            surfaceLevel2: EmberTokens.surfaceLevel2,
            surfaceLevel3: EmberTokens.surfaceLevel3
        }
        return colors[key] || EmberTokens.surfaceTrack
    }

    Component.onCompleted: {
        EmberTokens.themeOverride = "ember"
        EmberTokens.resourceMode = "balanced"
        focusPreview.forceActiveFocus()
        console.log("GALLERY_READY")
    }

    Timer {
        interval: 900
        running: gallery.smokeTest
        onTriggered: Qt.quit()
    }

    Flickable {
        anchors.fill: parent
        contentWidth: width
        contentHeight: content.implicitHeight + EmberTokens.space2xl * 2
        clip: true

        ColumnLayout {
            id: content
            x: EmberTokens.spaceXl
            y: EmberTokens.spaceXl
            width: gallery.width - EmberTokens.spaceXl * 2
            spacing: EmberTokens.spaceLg

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                GlassSectionHeader {
                    Layout.fillWidth: true
                    text: "Nabil Ember — Liquid Glass Design System"
                    titleSize: EmberTokens.typeDisplay
                }

                Repeater {
                    model: gallery.themeOptions
                    GlassButton {
                        required property var modelData
                        text: modelData.label
                        compact: true
                        active: EmberTokens.themeOverride === modelData.id
                        onClicked: EmberTokens.themeOverride = modelData.id
                    }
                }

                GlassToggle {
                    text: "Low resource"
                    compact: true
                    checked: EmberTokens.resourceMode === "low"
                    onToggled: (value) => EmberTokens.resourceMode = value ? "low" : "balanced"
                }
            }

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Palette"
                caption: EmberTokens.themePalette(EmberTokens.themeId).label
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                Repeater {
                    model: ["charcoal", "deepRed", "crimson", "orangeGlow", "statusOk", "statusWarn", "statusDanger", "surfaceLevel1", "surfaceLevel2", "surfaceLevel3"]
                    ColumnLayout {
                        id: swatch
                        required property string modelData
                        Layout.fillWidth: true
                        spacing: EmberTokens.spaceXs

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 54
                            radius: EmberTokens.radiusSm
                            color: gallery.paletteColor(swatch.modelData)
                            border.color: EmberTokens.borderRim
                            border.width: EmberTokens.borderWidth
                        }
                        Text {
                            Layout.fillWidth: true
                            text: swatch.modelData
                            color: EmberTokens.textSecondary
                            font.family: EmberTokens.fontMono
                            font.pixelSize: EmberTokens.typeCaption
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            GlassSectionHeader { Layout.fillWidth: true; text: "Typography" }

            GlassCard {
                Layout.fillWidth: true
                Layout.preferredHeight: 190

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: EmberTokens.cardPadding
                    spacing: EmberTokens.spaceXs

                    Text {
                        text: "Display · 26"
                        color: EmberTokens.textPrimary
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeDisplay
                        font.weight: EmberTokens.weightLight
                        font.letterSpacing: EmberTokens.trackingTight
                    }
                    Text {
                        text: "Heading · 19"
                        color: EmberTokens.textPrimary
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeHeading
                        font.weight: EmberTokens.weightDemiBold
                    }
                    Text {
                        text: "Title · 14   Body · 13   Caption · 11"
                        color: EmberTokens.textSecondary
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeBody
                    }
                    Text {
                        text: "METRIC 42°C   98%   12.4 MB/s"
                        color: EmberTokens.orangeGlow
                        font.family: EmberTokens.fontMono
                        font.pixelSize: EmberTokens.typeMetricCompact
                        font.weight: EmberTokens.weightDemiBold
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "Long secondary text elides cleanly at fractional scaling without wrapping into neighbouring controls."
                        color: EmberTokens.textMuted
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeCaption
                        elide: Text.ElideRight
                    }
                }
            }

            GlassSectionHeader { Layout.fillWidth: true; text: "Surfaces" }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceMd

                GlassSurface {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 108
                    level: 1
                    radius: EmberTokens.radiusMd
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: EmberTokens.cardPadding
                        Text { text: "Level 1"; color: EmberTokens.textPrimary; font.family: EmberTokens.fontUi; font.pixelSize: EmberTokens.typeTitle; font.weight: EmberTokens.weightDemiBold }
                        Text { text: "Compact panel / pill surface"; color: EmberTokens.textMuted; font.family: EmberTokens.fontUi; font.pixelSize: EmberTokens.typeCaption }
                    }
                }
                GlassCard {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 108
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: EmberTokens.cardPadding
                        Text { text: "Level 2"; color: EmberTokens.textPrimary; font.family: EmberTokens.fontUi; font.pixelSize: EmberTokens.typeTitle; font.weight: EmberTokens.weightDemiBold }
                        Text { text: "Popup / card surface"; color: EmberTokens.textMuted; font.family: EmberTokens.fontUi; font.pixelSize: EmberTokens.typeCaption }
                    }
                }
                GlassSurface {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 108
                    level: 3
                    radius: EmberTokens.radiusMd
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: EmberTokens.cardPadding
                        Text { text: "Level 3"; color: EmberTokens.textPrimary; font.family: EmberTokens.fontUi; font.pixelSize: EmberTokens.typeTitle; font.weight: EmberTokens.weightDemiBold }
                        Text { text: "Elevated interactive surface"; color: EmberTokens.textMuted; font.family: EmberTokens.fontUi; font.pixelSize: EmberTokens.typeCaption }
                    }
                }
            }

            GlassSectionHeader { Layout.fillWidth: true; text: "Buttons, toggles & pills" }

            GlassCard {
                Layout.fillWidth: true
                Layout.preferredHeight: 142

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: EmberTokens.cardPadding
                    spacing: EmberTokens.spaceMd

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: EmberTokens.spaceSm

                        GlassButton { id: focusPreview; text: "Keyboard focus"; Accessible.name: "Keyboard focus preview" }
                        GlassButton { text: "Default" }
                        GlassButton { text: "Active"; active: true }
                        GlassButton { text: "Disabled"; enabled: false }
                        GlassIconButton { icon: "▶"; accessibleName: "Play" }
                        GlassIconButton { icon: "⏸"; active: true; accessibleName: "Pause" }
                        GlassIconButton { icon: "⏭"; enabled: false; accessibleName: "Next" }
                        Item { Layout.fillWidth: true }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: EmberTokens.spaceMd

                        GlassToggle { text: "On"; checked: true }
                        GlassToggle { text: "Off"; checked: false }
                        GlassToggle { text: "Disabled"; checked: true; enabled: false }
                        GlassPill { Layout.preferredWidth: 108; Layout.preferredHeight: EmberTokens.pillHeight; active: true; Text { anchors.centerIn: parent; text: "Active pill"; color: EmberTokens.textPrimary; font.family: EmberTokens.fontUi; font.pixelSize: EmberTokens.typeCaption } }
                        GlassPill { Layout.preferredWidth: 108; Layout.preferredHeight: EmberTokens.pillHeight; hovered: true; Text { anchors.centerIn: parent; text: "Hover pill"; color: EmberTokens.textSecondary; font.family: EmberTokens.fontUi; font.pixelSize: EmberTokens.typeCaption } }
                        Item { Layout.fillWidth: true }
                    }
                }
            }

            GlassSectionHeader { Layout.fillWidth: true; text: "Sliders, progress & status" }

            GlassCard {
                Layout.fillWidth: true
                Layout.preferredHeight: 170

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: EmberTokens.cardPadding
                    spacing: EmberTokens.spaceMd

                    GlassSlider {
                        Layout.fillWidth: true
                        from: 0; to: 100; stepSize: 5; value: 62
                        Accessible.name: "Balanced slider preview"
                    }
                    GlassSlider {
                        Layout.fillWidth: true
                        from: 0; to: 100; stepSize: 5; value: 34
                        enabled: false
                        Accessible.name: "Disabled slider preview"
                    }
                    GlassProgressBar {
                        Layout.fillWidth: true
                        value: 68
                        accessibleName: "Progress preview"
                    }
                    GlassProgressBar {
                        Layout.fillWidth: true
                        value: 42
                        useGradient: false
                        accentEnd: EmberTokens.orangeGlow
                        accessibleName: "Orange progress preview"
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: EmberTokens.spaceLg
                        GlassStatusIndicator { status: "ok"; text: "OK" }
                        GlassStatusIndicator { status: "warn"; text: "Warning" }
                        GlassStatusIndicator { status: "danger"; text: "Danger" }
                        GlassStatusIndicator { status: "accent"; text: "Accent" }
                        GlassStatusIndicator { status: "neutral"; text: "Neutral" }
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                text: EmberTokens.lowResource
                    ? "Low resource mode: animations disabled, specular sheen hidden."
                    : "Balanced mode: subtle 80–180 ms interaction feedback, visibility-gated transitions."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
            }

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Ember Control Center v2"
                caption: "Isolated preview · mock state"
            }

            ControlCenterPreview {
                Layout.fillWidth: true
                previewTheme: EmberTokens.themeOverride !== "" ? EmberTokens.themeOverride : "ember"
                lowResourceMode: EmberTokens.resourceMode === "low"
                scenario: gallery.previewScenario
                panelWidth: gallery.previewPanelWidth
                onThemeRequested: (id) => EmberTokens.themeOverride = id
                onLowResourceRequested: (low) => EmberTokens.resourceMode = low ? "low" : "balanced"
                onScenarioRequested: (id) => gallery.previewScenario = id
                onPanelWidthRequested: (width) => gallery.previewPanelWidth = width
            }

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Ember Smart Launcher v2"
                caption: "Isolated preview · mock fixtures"
            }

            LauncherPreview {
                Layout.fillWidth: true
                previewTheme: EmberTokens.themeOverride !== "" ? EmberTokens.themeOverride : "ember"
                lowResourceMode: EmberTokens.resourceMode === "low"
                scenario: gallery.launcherScenario
                panelWidth: gallery.launcherPanelWidth
                onThemeRequested: (id) => EmberTokens.themeOverride = id
                onLowResourceRequested: (low) => EmberTokens.resourceMode = low ? "low" : "balanced"
                onScenarioRequested: (id) => gallery.launcherScenario = id
                onPanelWidthRequested: (width) => gallery.launcherPanelWidth = width
            }

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Ember Settings v2"
                caption: "Isolated preview · mock state"
            }

            SettingsPreview {
                Layout.fillWidth: true
                previewTheme: EmberTokens.themeOverride !== "" ? EmberTokens.themeOverride : "ember"
                lowResourceMode: EmberTokens.resourceMode === "low"
                scenario: gallery.settingsScenario
                panelHeight: 720
                onThemeRequested: (id) => EmberTokens.themeOverride = id
                onLowResourceRequested: (low) => EmberTokens.resourceMode = low ? "low" : "balanced"
                onScenarioRequested: (id) => gallery.settingsScenario = id
            }
        }
    }
}
