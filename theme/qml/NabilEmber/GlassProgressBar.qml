import QtQuick

Rectangle {
    id: bar

    property real value: 0.0 // 0..100
    property color accentStart: EmberTokens.deepRed
    property color accentEnd: EmberTokens.crimson
    property bool useGradient: true

    implicitHeight: 7
    radius: height / 2
    color: EmberTokens.surfaceTrack
    clip: true

    Rectangle {
        height: parent.height
        radius: parent.radius
        width: parent.width * Math.max(0, Math.min(bar.value, 100)) / 100
        color: bar.useGradient ? "transparent" : bar.accentEnd

        gradient: bar.useGradient ? fillGrad : null
        Gradient {
            id: fillGrad
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: bar.accentStart }
            GradientStop { position: 1.0; color: bar.accentEnd }
        }

        Behavior on width {
            enabled: EmberTokens.animNormal > 0 && bar.visible
            NumberAnimation { duration: EmberTokens.animNormal; easing.type: Easing.OutCubic }
        }
    }
}
