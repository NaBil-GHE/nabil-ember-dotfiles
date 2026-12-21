import QtQuick

Rectangle {
    id: btn

    property string text: ""
    property bool active: false
    property bool compact: false
    signal clicked()
    opacity: enabled ? 1 : 0.48
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: if (btn.enabled) btn.clicked()
    Keys.onReturnPressed: if (btn.enabled) btn.clicked()
    Keys.onEnterPressed: if (btn.enabled) btn.clicked()
    Keys.onSpacePressed: if (btn.enabled) btn.clicked()

    implicitHeight: compact ? 28 : 34
    implicitWidth: labelText.implicitWidth + (compact ? 18 : 24)
    radius: EmberTokens.radiusSm
    color: (mouseArea.pressed && btn.enabled)
        ? EmberTokens.deepRed
        : (active ? EmberTokens.surfaceActive : (mouseArea.containsMouse && btn.enabled ? EmberTokens.surfaceHover : EmberTokens.surfaceCard))
    border.color: btn.activeFocus && btn.enabled
        ? EmberTokens.borderFocus
        : (active
            ? EmberTokens.crimson
            : (mouseArea.containsMouse && btn.enabled ? EmberTokens.borderFocus : EmberTokens.borderSubtle))
    border.width: btn.activeFocus && btn.enabled ? 2 : 1

    Behavior on color {
        enabled: EmberTokens.animFast > 0 && btn.visible
        ColorAnimation { duration: EmberTokens.animFast }
    }

    Text {
        id: labelText
        anchors.centerIn: parent
        text: btn.text
        color: EmberTokens.textPrimary
        font.family: EmberTokens.fontUi
        font.pixelSize: btn.compact ? EmberTokens.textSm : EmberTokens.textMd
        font.bold: btn.active
        elide: Text.ElideRight
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: btn.enabled
        hoverEnabled: true
        cursorShape: btn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            btn.forceActiveFocus()
            btn.clicked()
        }
    }
}
