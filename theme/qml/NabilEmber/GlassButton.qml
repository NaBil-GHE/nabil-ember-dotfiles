import QtQuick

Rectangle {
    id: btn

    property string text: ""
    property bool active: false
    property bool compact: false
    signal clicked()
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onSpacePressed: clicked()
    opacity: enabled ? 1 : 0.48

    implicitHeight: compact ? 28 : 34
    implicitWidth: labelText.implicitWidth + (compact ? 18 : 24)
    radius: EmberTokens.radiusSm
    color: mouseArea.pressed
        ? EmberTokens.deepRed
        : (active ? EmberTokens.surfaceActive : (mouseArea.containsMouse ? EmberTokens.surfaceHover : EmberTokens.surfaceCard))
    border.color: active
        ? EmberTokens.crimson
        : (mouseArea.containsMouse || btn.activeFocus ? EmberTokens.borderFocus : EmberTokens.borderSubtle)
    border.width: 1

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
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
