import QtQuick

Rectangle {
    id: pill

    property bool hovered: false
    property bool active: false

    radius: height / 2
    color: active ? EmberTokens.surfaceActive : (hovered ? EmberTokens.surfaceHover : EmberTokens.surfacePanel)
    border.color: (hovered || active) ? EmberTokens.borderFocus : EmberTokens.borderRim
    border.width: 1

    Behavior on color {
        enabled: EmberTokens.animFast > 0 && pill.visible
        ColorAnimation { duration: EmberTokens.animFast }
    }
    Behavior on border.color {
        enabled: EmberTokens.animFast > 0 && pill.visible
        ColorAnimation { duration: EmberTokens.animFast }
    }
}
