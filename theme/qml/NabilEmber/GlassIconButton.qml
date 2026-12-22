import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: btn

    property string icon: ""
    property string iconName: ""
    property string accessibleName: ""
    property bool active: false
    property int iconSize: EmberTokens.typeBody
    property int buttonSize: EmberTokens.iconButtonSize
    signal clicked()

    implicitWidth: buttonSize
    implicitHeight: buttonSize
    radius: width / 2
    color: !enabled
        ? EmberTokens.surfaceDisabled
        : (mouseArea.pressed
            ? EmberTokens.surfacePressed
            : (active
                ? EmberTokens.surfaceSelected
                : (mouseArea.containsMouse ? EmberTokens.surfaceHover : "transparent")))
    border.color: !enabled
        ? EmberTokens.borderDisabled
        : (btn.activeFocus ? EmberTokens.borderFocus : (active ? EmberTokens.borderActive : "transparent"))
    border.width: btn.activeFocus && btn.enabled ? EmberTokens.focusRingWidth : EmberTokens.borderWidth
    opacity: enabled ? 1 : 0.42
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: btn.accessibleName !== "" ? btn.accessibleName : btn.icon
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

    Kirigami.Icon {
        anchors.centerIn: parent
        visible: btn.iconName !== ""
        width: Math.max(14, btn.iconSize + 3)
        height: width
        source: btn.iconName
        color: !btn.enabled
            ? EmberTokens.textDisabled
            : (btn.active ? EmberTokens.textPrimary : EmberTokens.textSecondary)
        isMask: true
    }

    Text {
        anchors.centerIn: parent
        visible: btn.iconName === ""
        text: btn.icon
        color: !btn.enabled
            ? EmberTokens.textDisabled
            : (btn.active ? EmberTokens.textPrimary : EmberTokens.textSecondary)
        font.family: EmberTokens.fontUi
        font.pixelSize: btn.iconSize
        font.weight: EmberTokens.weightMedium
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
