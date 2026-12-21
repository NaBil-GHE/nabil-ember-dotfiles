import QtQuick

Rectangle {
    id: btn

    property string text: ""
    property string accessibleName: ""
    property bool active: false
    property color textColor: EmberTokens.textSecondary
    property int pixelSize: EmberTokens.textSm
    property bool bold: true
    property int horizontalPadding: 4
    property int minWidth: 20
    property int minHeight: 20
    signal clicked()

    implicitWidth: Math.max(minWidth, labelText.implicitWidth + horizontalPadding * 2)
    implicitHeight: Math.max(minHeight, labelText.implicitHeight + 2)
    radius: EmberTokens.radiusSm
    color: active ? EmberTokens.surfaceActive : (mouseArea.containsMouse && enabled ? EmberTokens.surfaceHover : "transparent")
    border.width: btn.activeFocus && btn.enabled ? 2 : 0
    border.color: EmberTokens.borderFocus
    opacity: enabled ? 1 : 0.42

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: accessibleName !== "" ? accessibleName : text
    Accessible.onPressAction: if (btn.enabled) btn.clicked()
    Keys.onReturnPressed: if (btn.enabled) btn.clicked()
    Keys.onEnterPressed: if (btn.enabled) btn.clicked()
    Keys.onSpacePressed: if (btn.enabled) btn.clicked()

    Behavior on color {
        enabled: EmberTokens.animFast > 0 && btn.visible
        ColorAnimation { duration: EmberTokens.animFast }
    }

    Text {
        id: labelText
        anchors.centerIn: parent
        width: Math.min(implicitWidth, Math.max(0, btn.width - 2))
        text: btn.text
        elide: Text.ElideRight
        color: btn.enabled ? btn.textColor : EmberTokens.textMuted
        font.family: EmberTokens.fontUi
        font.pixelSize: btn.pixelSize
        font.bold: btn.bold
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
