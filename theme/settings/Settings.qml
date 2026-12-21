import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.plasma.plasma5support as Support

ApplicationWindow {
    id: app
    width: 680
    height: 640
    minimumWidth: 560
    minimumHeight: 600
    visible: true
    title: "Ember Settings"
    color: "#0D0D11"
    font.family: "Ubuntu Sans"
    property string theme: ""
    property string wallpaper: ""
    property string performance: ""
    property bool focusMode: false
    property bool gaming: false
    property bool automatic: false
    property bool busy: false
    property string message: ""
    property color accent: "#FF3547"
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
        implicitHeight: 44
        hoverEnabled: true
        background: Rectangle {
            radius: 12
            color: button.down ? "#393942" : button.hovered ? "#292933" : "#1B1B23"
            border.width: button.visualFocus ? 2 : 1
            border.color: button.visualFocus ? "#F2F2F5" : button.selected ? app.accent : "#30303A"
            Behavior on color { ColorAnimation { duration: app.performance === "low" ? 0 : 120 } }
        }
        contentItem: Item {
            implicitHeight: 44
            Row {
                anchors.centerIn: parent
                spacing: 9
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
                    color: "#F2F2F5"
                    font.pixelSize: 14
                    font.weight: button.selected ? Font.DemiBold : Font.Normal
                }
            }
        }
    }
    component Heading: Text {
        color: "#F2F2F5"
        font.pixelSize: 17
        font.weight: Font.DemiBold
        Layout.topMargin: 6
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 28
        spacing: 12
        enabled: !app.busy
        RowLayout {
            Heading { text: "Ember Settings"; font.pixelSize: 26; Layout.fillWidth: true }
            Text { text: app.busy ? "Applying…" : "Plasma 6"; color: "#ACAEBF"; font.pixelSize: 13 }
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 100
            clip: true
            Rectangle { anchors.fill: parent; color: "#221820" }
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
                anchors.left: parent.left; anchors.leftMargin: 22
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                Text {
                    id: clock
                    color: "white"; font.pixelSize: 42; font.weight: Font.Light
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
                    color: "#F2F2F5"; font.pixelSize: 13
                    text: Qt.formatDate(new Date(), "dddd, d MMMM")
                }
            }
            ActionButton {
                anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 16
                width: 152
                text: "Next wallpaper  ›"
                onClicked: app.apply("wallpaper next")
            }
        }
        Heading { text: "Appearance" }
        RowLayout {
            spacing: 10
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
        RowLayout {
            Text { text: "Match accent to wallpaper"; color: "#CCCCDA"; font.pixelSize: 14; Layout.fillWidth: true }
            ActionButton {
                Layout.maximumWidth: 110
                text: app.automatic ? "On" : "Off"
                selected: app.automatic
                onClicked: app.apply(app.automatic ? "accent off" : "accent auto")
            }
        }
        Heading { text: "Session" }
        RowLayout {
            spacing: 10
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
            color: app.message ? "#FF8791" : "#ACAEBF"
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            font.pixelSize: 13
        }
    }
}
