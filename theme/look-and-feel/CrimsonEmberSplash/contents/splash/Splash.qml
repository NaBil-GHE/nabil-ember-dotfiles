import QtQuick

Rectangle {
    id: root
    color: "#151419"

    property int stage: 0

    // Subtle ambient center glow
    Rectangle {
        width: 420
        height: 420
        radius: 210
        anchors.centerIn: parent
        color: "#18EF2929"
        opacity: 0.55

        SequentialAnimation on scale {
            loops: Animation.Infinite
            NumberAnimation { from: 0.92; to: 1.08; duration: 1600; easing.type: Easing.InOutSine }
            NumberAnimation { from: 1.08; to: 0.92; duration: 1600; easing.type: Easing.InOutSine }
        }
    }

    Item {
        id: centerStage
        anchors.centerIn: parent
        width: 240
        height: 240
        opacity: 0

        Component.onCompleted: fadeIn.start()

        NumberAnimation {
            id: fadeIn
            target: centerStage
            property: "opacity"
            from: 0
            to: 1
            duration: 600
            easing.type: Easing.OutCubic
        }

        // Outer rotating Crimson Red arc
        Canvas {
            id: outerRing
            anchors.centerIn: parent
            width: 150
            height: 150
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                ctx.lineWidth = 3.5
                ctx.lineCap = "round"
                ctx.strokeStyle = "#EF2929"
                ctx.beginPath()
                ctx.arc(width / 2, height / 2, 66, 0, Math.PI * 1.35)
                ctx.stroke()
            }
            RotationAnimator on rotation {
                from: 0
                to: 360
                duration: 1800
                loops: Animation.Infinite
                running: true
            }
        }

        // Inner counter-rotating Orange Glow arc
        Canvas {
            id: innerRing
            anchors.centerIn: parent
            width: 118
            height: 118
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                ctx.lineWidth = 2.5
                ctx.lineCap = "round"
                ctx.strokeStyle = "#FF651C"
                ctx.beginPath()
                ctx.arc(width / 2, height / 2, 50, 0, Math.PI * 1.1)
                ctx.stroke()
            }
            RotationAnimator on rotation {
                from: 360
                to: 0
                duration: 1300
                loops: Animation.Infinite
                running: true
            }
        }

        // Center Liquid Glass lens medallion
        Rectangle {
            anchors.centerIn: parent
            width: 82
            height: 82
            radius: 41
            color: "#66151419"
            border.color: "#88EF2929"
            border.width: 1.2
            clip: true

            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: 40
                border.color: "#38FFFFFF"
                border.width: 1
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#36FFFFFF" }
                    GradientStop { position: 0.42; color: "#08FFFFFF" }
                    GradientStop { position: 0.78; color: "#00FFFFFF" }
                    GradientStop { position: 1.0; color: "#22EF2929" }
                }
            }

            Text {
                anchors.centerIn: parent
                text: "N"
                color: "#FFFFFF"
                font.family: "Ubuntu Sans"
                font.pixelSize: 34
                font.bold: true
            }
        }
    }

    // Title + stage progress bar
    Column {
        anchors.top: centerStage.bottom
        anchors.topMargin: 28
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 14

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "NABIL EMBER"
            color: "#F0EBEE"
            font.family: "Ubuntu Sans"
            font.pixelSize: 16
            font.bold: true
            font.letterSpacing: 4.5
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 220
            height: 4
            radius: 2
            color: "#25232C"

            Rectangle {
                height: parent.height
                radius: 2
                width: parent.width * Math.min(Math.max(root.stage, 1), 6) / 6
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#8D080D" }
                    GradientStop { position: 0.55; color: "#EF2929" }
                    GradientStop { position: 1.0; color: "#FF651C" }
                }
                Behavior on width {
                    NumberAnimation { duration: 350; easing.type: Easing.OutCubic }
                }
            }
        }
    }
}
