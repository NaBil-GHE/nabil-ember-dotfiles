import QtQuick

Rectangle {
    id: surface

    property bool showSpecular: !EmberTokens.lowResource
    property color rimColor: EmberTokens.borderRim
    property real rimWidth: 1

    radius: EmberTokens.radiusLg
    color: EmberTokens.surfaceGlass
    border.color: rimColor
    border.width: rimWidth
    clip: true

    // Single lightweight specular gradient layer (no ShaderEffect, no DropShadow)
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        visible: surface.showSpecular && surface.visible
        radius: Math.max(0, surface.radius - 1)
        border.color: EmberTokens.specularEdge
        border.width: 1
        gradient: Gradient {
            GradientStop { position: 0.0; color: EmberTokens.specularTop }
            GradientStop { position: 0.42; color: EmberTokens.specularMid }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }
}
