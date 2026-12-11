import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "NabilEmber"

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    property string hoursText: ""
    property string minutesText: ""
    property string dateText: ""
    property string greetingText: ""
    property int lastHour: -1
    property int lastDay: -1

    function updateClock() {
        const now = new Date()
        const h = now.getHours()
        const d = now.getDate()

        root.hoursText = Qt.formatTime(now, "hh")
        root.minutesText = Qt.formatTime(now, "mm")

        if (d !== root.lastDay) {
            root.lastDay = d
            root.dateText = Qt.formatDate(now, "dddd  •  dd MMM yyyy").toUpperCase()
        }
        if (h !== root.lastHour) {
            root.lastHour = h
            if (h >= 5 && h < 12) root.greetingText = "GOOD MORNING, NABIL"
            else if (h >= 12 && h < 18) root.greetingText = "GOOD AFTERNOON, NABIL"
            else if (h >= 18 && h < 23) root.greetingText = "GOOD EVENING, NABIL"
            else root.greetingText = "LATE NIGHT, NABIL"
        }

        // Minute-aligned timer: wakes once per minute instead of polling
        minuteTimer.interval = Math.max(1000, (60 - now.getSeconds()) * 1000 + 50)
    }

    Component.onCompleted: updateClock()
    onVisibleChanged: if (visible) updateClock()

    Timer {
        id: minuteTimer
        interval: 60000
        running: root.visible
        repeat: true
        onTriggered: root.updateClock()
    }

    fullRepresentation: Item {
        Layout.minimumWidth: 320
        Layout.minimumHeight: 155
        Layout.preferredWidth: 380
        Layout.preferredHeight: 170

        GlassSurface {
            anchors.centerIn: parent
            width: contentCol.implicitWidth + 48
            height: contentCol.implicitHeight + 30
            radius: 20

            ColumnLayout {
                id: contentCol
                anchors.centerIn: parent
                spacing: 7

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.greetingText
                    color: EmberTokens.orangeGlow
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.textSm
                    font.bold: true
                    font.letterSpacing: 3.0
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: EmberTokens.spaceXs

                    Text {
                        text: root.hoursText
                        color: EmberTokens.textPrimary
                        font.family: EmberTokens.fontUi
                        font.pixelSize: 62
                        font.weight: Font.Bold
                    }

                    Text {
                        text: ":"
                        color: EmberTokens.crimson
                        font.family: EmberTokens.fontUi
                        font.pixelSize: 56
                        font.weight: Font.Bold
                    }

                    Text {
                        text: root.minutesText
                        color: EmberTokens.orangeGlow
                        font.family: EmberTokens.fontUi
                        font.pixelSize: 62
                        font.weight: Font.Light
                    }
                }

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 240
                    height: 2
                    radius: 1
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.25; color: EmberTokens.deepRed }
                        GradientStop { position: 0.55; color: EmberTokens.crimson }
                        GradientStop { position: 0.85; color: EmberTokens.orangeGlow }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.dateText
                    color: EmberTokens.textSecondary
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.textMd
                    font.letterSpacing: 2.2
                }
            }
        }
    }
}
