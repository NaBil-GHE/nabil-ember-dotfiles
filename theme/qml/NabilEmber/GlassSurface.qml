import QtQuick

Rectangle {
    id: surface

    // 1 = compact panel, 2 = popup/card, 3 = elevated interactive surface
    property int level: 2
    property bool showSpecular: !EmberTokens.lowResource
    property color rimColor: EmberTokens.borderRim
    property real rimWidth: EmberTokens.borderWidth
    property bool interactive: false
    property bool hovered: false
    property bool pressed: false
    property bool selected: false
    property string accessibleName: ""
    signal clicked()

    readonly property bool isHovered: interactive && enabled && (hovered || pointer.containsMouse)
    readonly property bool isPressed: interactive && enabled && (pressed || pointer.pressed)
    readonly property color levelColor: level <= 1
        ? EmberTokens.surfaceLevel1
        : (level === 2 ? EmberTokens.surfaceLevel2 : EmberTokens.surfaceLevel3)

    radius: EmberTokens.radiusLg
    color: !enabled
        ? EmberTokens.surfaceDisabled
        : (isPressed
            ? EmberTokens.surfacePressed
            : (selected
                ? EmberTokens.surfaceSelected
                : (isHovered ? EmberTokens.surfaceLevel3 : levelColor)))
    border.color: !enabled
        ? EmberTokens.borderDisabled
        : (activeFocus
            ? EmberTokens.borderFocus
            : (isPressed || selected
                ? EmberTokens.borderActive
                : (isHovered ? EmberTokens.borderHover : rimColor)))
    border.width: activeFocus && enabled ? EmberTokens.focusRingWidth : rimWidth
    clip: true
    opacity: enabled ? 1 : 0.5
    activeFocusOnTab: interactive
    Accessible.role: interactive ? Accessible.Button : Accessible.Pane
    Accessible.name: accessibleName
    Accessible.onPressAction: if (interactive && enabled) surface.clicked()
    Keys.onReturnPressed: if (interactive && enabled) surface.clicked()
    Keys.onEnterPressed: if (interactive && enabled) surface.clicked()
    Keys.onSpacePressed: if (interactive && enabled) surface.clicked()

    Behavior on color {
        enabled: surface.interactive && EmberTokens.animFast > 0 && surface.visible
        ColorAnimation { duration: EmberTokens.animFast }
    }
    Behavior on border.color {
        enabled: surface.interactive && EmberTokens.animFast > 0 && surface.visible
        ColorAnimation { duration: EmberTokens.animFast }
    }

    // Single lightweight specular gradient layer (no ShaderEffect, no DropShadow).
    Rectangle {
        anchors.fill: parent
        anchors.margins: EmberTokens.borderWidth
        visible: surface.showSpecular && surface.visible
        radius: Math.max(0, surface.radius - EmberTokens.borderWidth)
        border.color: EmberTokens.specularEdge
        border.width: EmberTokens.borderWidth
        gradient: Gradient {
            GradientStop { position: 0.0; color: EmberTokens.specularTop }
            GradientStop { position: 0.42; color: EmberTokens.specularMid }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: surface.interactive
        hoverEnabled: true
        cursorShape: surface.interactive && surface.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (!surface.interactive || !surface.enabled) return
            surface.forceActiveFocus()
            surface.clicked()
        }
    }
}
