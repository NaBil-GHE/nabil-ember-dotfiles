import QtQuick

Rectangle {
    id: btn

    property string text: ""
    property string accessibleName: ""
    property bool active: false
    property bool compact: false
    property color textColor: active ? EmberTokens.textPrimary : EmberTokens.textSecondary
    signal clicked()

    implicitHeight: compact ? EmberTokens.controlHeightCompact : EmberTokens.controlHeight
    implicitWidth: Math.max(implicitHeight, labelText.implicitWidth + (compact ? EmberTokens.spaceLg : EmberTokens.spaceXl))
    radius: EmberTokens.radiusSm
    color: !enabled
        ? EmberTokens.surfaceDisabled
        : (mouseArea.pressed
            ? EmberTokens.surfacePressed
            : (active
                ? EmberTokens.surfaceSelected
                : (mouseArea.containsMouse ? EmberTokens.surfaceHover : EmberTokens.surfaceCard)))
    border.color: !enabled
        ? EmberTokens.borderDisabled
        : (btn.activeFocus
            ? EmberTokens.borderFocus
            : (active
                ? EmberTokens.borderActive
                : (mouseArea.containsMouse ? EmberTokens.borderHover : EmberTokens.borderSubtle)))
    border.width: btn.activeFocus && btn.enabled ? EmberTokens.focusRingWidth : EmberTokens.borderWidth
    opacity: enabled ? 1 : 0.48
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: btn.accessibleName !== "" ? btn.accessibleName : btn.text
    Accessible.onPressAction: if (btn.enabled) btn.clicked()
    Keys.onReturnPressed: if (btn.enabled) btn.clicked()
    Keys.onEnterPressed: if (btn.enabled) btn.clicked()
    Keys.onSpacePressed: if (btn.enabled) btn.clicked()

    Behavior on color {
        enabled: EmberTokens.animFast > 0 && btn.visible
        ColorAnimation { duration: EmberTokens.animFast }
    }
    Behavior on border.color {
        enabled: EmberTokens.animFast > 0 && btn.visible
        ColorAnimation { duration: EmberTokens.animFast }
    }

    Text {
        id: labelText
        anchors.centerIn: parent
        width: Math.min(implicitWidth, Math.max(0, btn.width - (btn.compact ? EmberTokens.spaceLg : EmberTokens.spaceXl)))
        text: btn.text
        color: btn.enabled ? btn.textColor : EmberTokens.textDisabled
        font.family: EmberTokens.fontUi
        font.pixelSize: btn.compact ? EmberTokens.textSm : EmberTokens.typeBody
        font.weight: btn.active ? EmberTokens.weightDemiBold : EmberTokens.weightMedium
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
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
