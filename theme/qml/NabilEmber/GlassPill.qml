import QtQuick

Rectangle {
    id: pill

    property bool hovered: false
    property bool active: false
    property bool pressed: false
    property int level: 1
    property bool showSpecular: !EmberTokens.lowResource

    readonly property bool isHovered: enabled && hovered
    readonly property bool isPressed: enabled && pressed

    radius: height / 2
    color: !enabled
        ? EmberTokens.surfaceDisabled
        : (isPressed
            ? EmberTokens.surfacePressed
            : (active
                ? EmberTokens.surfaceSelected
                : (isHovered
                    ? EmberTokens.surfaceHover
                    : (level <= 1 ? EmberTokens.surfaceLevel1 : EmberTokens.surfaceLevel2))))
    border.color: !enabled
        ? EmberTokens.borderDisabled
        : (activeFocus
            ? EmberTokens.borderFocus
            : (active
                ? EmberTokens.borderActive
                : (isHovered ? EmberTokens.borderHover : EmberTokens.borderRim)))
    border.width: activeFocus && enabled ? EmberTokens.focusRingWidth : EmberTokens.borderWidth
    opacity: enabled ? 1 : 0.55
    clip: true

    Behavior on color {
        enabled: EmberTokens.animFast > 0 && pill.visible
        ColorAnimation { duration: EmberTokens.animFast }
    }
    Behavior on border.color {
        enabled: EmberTokens.animFast > 0 && pill.visible
        ColorAnimation { duration: EmberTokens.animFast }
    }

    // Restrained single-pixel top sheen; no extra blur or shader.
    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: EmberTokens.borderWidth
        anchors.leftMargin: EmberTokens.spaceXs
        anchors.rightMargin: EmberTokens.spaceXs
        height: EmberTokens.borderWidth
        color: EmberTokens.specularTop
        visible: pill.showSpecular && pill.visible && !EmberTokens.lowResource
    }
}
