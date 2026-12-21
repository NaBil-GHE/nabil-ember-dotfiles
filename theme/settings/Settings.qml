pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.plasma.plasma5support as Support
import "../qml/NabilEmber"

ApplicationWindow {
    id: app
    width: 680
    height: 640
    minimumWidth: 560
    minimumHeight: 600
    visible: true
    title: "Ember Settings"
    color: EmberTokens.charcoal
    font.family: EmberTokens.fontUi
    property string theme: ""
    property string wallpaper: ""
    property string performance: ""
    property bool focusMode: false
    property bool gaming: false
    property bool automatic: false
    property bool busy: false
    property string message: ""
    property color accent: EmberTokens.accent
    readonly property string cli: '"$HOME/.local/bin/nabil-os" '

    function apply(command) {
        if (busy) return
        busy = true
        message = ""
        runner.connectSource(cli + command)
    }
    Component.onCompleted: apply("ui-state")
    Support.DataSource {
        id: runner
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source)
            app.busy = false
            if (data["exit code"] !== 0) {
                app.message = (data.stderr || data.stdout || "Could not apply setting").trim()
            } else if (source === app.cli + "ui-state") {
                const state = data.stdout.trim().split("\n")
                app.theme = state[0]
                app.performance = state[1]
                app.focusMode = state[2] === "on"
                app.gaming = state[3] === "on"
                app.automatic = state[4] === "on"
                app.wallpaper = state[5] || ""
                EmberTokens.themeOverride = app.theme || "ember"
                EmberTokens.resourceMode = app.performance === "low" ? "low" : ""
                app.accent = EmberTokens.themePalette(app.theme).accent
            } else {
                Qt.callLater(() => app.apply("ui-state"))
            }
        }
    }
    component ActionButton: Button {
        id: button
        property color swatch: "transparent"
        property bool selected: false
        Layout.fillWidth: true
        implicitHeight: EmberTokens.controlHeightLarge
        hoverEnabled: true
        background: Rectangle {
            radius: EmberTokens.radiusMd
            color: button.down
                ? EmberTokens.surfacePressed
                : (button.hovered ? EmberTokens.surfaceHover : EmberTokens.surfaceCard)
            border.width: button.visualFocus ? EmberTokens.focusRingWidth : EmberTokens.borderWidth
            border.color: button.visualFocus
                ? EmberTokens.borderFocus
                : (button.selected ? app.accent : EmberTokens.borderRim)
            Behavior on color {
                enabled: EmberTokens.animFast > 0 && button.visible
                ColorAnimation { duration: EmberTokens.animFast }
            }
        }
        contentItem: Item {
            implicitHeight: EmberTokens.controlHeightLarge
            Row {
                anchors.centerIn: parent
                spacing: EmberTokens.spaceSm
                Rectangle {
                    id: dot
                    width: 14; height: 14; radius: 7
                    anchors.verticalCenter: parent.verticalCenter
                    color: button.swatch
                    visible: color.a > 0
                }
                Text {
                    id: caption
                    anchors.verticalCenter: parent.verticalCenter
                    text: button.text
                    color: button.enabled ? EmberTokens.textPrimary : EmberTokens.textDisabled
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeTitle
                    font.weight: button.selected ? EmberTokens.weightDemiBold : EmberTokens.weightRegular
                }
            }
        }
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: EmberTokens.spaceXl + EmberTokens.spaceXs
        spacing: EmberTokens.spaceMd
        enabled: !app.busy
        RowLayout {
            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Ember Settings"
                titleSize: EmberTokens.typeDisplay
            }
            Text {
                text: app.busy ? "Applying…" : "Plasma 6"
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeBody
            }
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 100
            clip: true
            Rectangle { anchors.fill: parent; color: EmberTokens.surfaceCard }
            Image {
                source: app.wallpaper
                anchors.fill: parent
                sourceSize.width: 1280
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#D90D0D11" }
                    GradientStop { position: 1; color: "#140D0D11" }
                }
            }
            Column {
                anchors.left: parent.left; anchors.leftMargin: EmberTokens.spaceXl
                anchors.verticalCenter: parent.verticalCenter
                spacing: EmberTokens.spaceXs
                Text {
                    id: clock
                    color: EmberTokens.textPrimary
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.text2xl + 14
                    font.weight: EmberTokens.weightLight
                    text: Qt.formatTime(new Date(), "hh:mm")
                    Timer {
                        id: clockTimer
                        running: app.visible
                        repeat: false
                        interval: 60000 - (new Date().getSeconds() * 1000 + new Date().getMilliseconds()) + 50
                        onTriggered: {
                            clock.text = Qt.formatTime(new Date(), "hh:mm")
                            interval = 60000 - (new Date().getSeconds() * 1000 + new Date().getMilliseconds()) + 50
                            restart()
                        }
                    }
                }
                Text {
                    color: EmberTokens.textSecondary
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeBody
                    text: Qt.formatDate(new Date(), "dddd, d MMMM")
                }
            }
            ActionButton {
                anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: EmberTokens.spaceLg
                width: 152
                text: "Next wallpaper  ›"
                onClicked: app.apply("wallpaper next")
            }
        }
        GlassSectionHeader { Layout.fillWidth: true; text: "Appearance" }
        RowLayout {
            spacing: EmberTokens.spaceSm + 2
            Repeater {
                model: ["Ember", "Ice", "Nordic", "Minimal"]
                ActionButton {
                    required property string modelData
                    required property int index
                    text: modelData
                    swatch: ["#FF3547", "#38BDF8", "#88C0D0", "#B9BBC7"][index]
                    selected: app.theme === modelData.toLowerCase()
                    onClicked: app.apply("theme " + modelData.toLowerCase())
                }
            }
        }
        GlassToggle {
            Layout.fillWidth: true
            text: "Match accent to wallpaper"
            checked: app.automatic
            onToggled: (value) => app.apply(value ? "accent auto" : "accent off")
        }
        GlassSectionHeader { Layout.fillWidth: true; text: "Session" }
        RowLayout {
            spacing: EmberTokens.spaceSm + 2
            ActionButton {
                text: "Focus"
                selected: app.focusMode
                onClicked: app.apply(app.focusMode ? "focus off" : "focus on")
            }
            ActionButton {
                text: "Gaming"
                selected: app.gaming
                onClicked: app.apply(app.gaming ? "gaming off" : "gaming on")
            }
            ActionButton {
                text: "Low resource"
                selected: app.performance === "low"
                enabled: !app.gaming
                opacity: enabled ? 1 : 0.55
                onClicked: app.apply(selected ? "perf balanced" : "perf low")
            }
        }
        Text {
            Layout.fillWidth: true
            text: app.message || (app.focusMode ? "Notifications paused" : "Notifications unchanged") +
                  "   ·   " + (app.performance === "low" ? "Reduced effects" : "Balanced effects")
            color: app.message ? EmberTokens.textDanger : EmberTokens.textMuted
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            font.family: EmberTokens.fontUi
            font.pixelSize: EmberTokens.typeBody
        }
    }
}
