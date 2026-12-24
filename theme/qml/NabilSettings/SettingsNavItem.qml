pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../NabilEmber"

Rectangle {
    id: navItem

    property string text: ""
    property string caption: ""
    property bool active: false
    property bool horizontal: false

    signal clicked()

    Text {
        id: measureLabel
        visible: false
        text: navItem.text
        font.family: EmberTokens.fontUi
        font.pixelSize: EmberTokens.typeBody
        font.weight: navItem.active ? EmberTokens.weightDemiBold : EmberTokens.weightMedium
    }

    implicitWidth: horizontal ? Math.max(92, measureLabel.implicitWidth + EmberTokens.spaceLg * 2) : 208
    implicitHeight: horizontal ? EmberTokens.controlHeight : 50
    radius: EmberTokens.radiusSm
    color: !enabled
        ? EmberTokens.surfaceDisabled
        : (pointer.pressed
            ? EmberTokens.surfacePressed
            : (active
                ? EmberTokens.surfaceSelected
                : (pointer.containsMouse ? EmberTokens.surfaceHover : "transparent")))
    border.width: activeFocus && enabled ? EmberTokens.focusRingWidth : EmberTokens.borderWidth
    border.color: activeFocus && enabled
        ? EmberTokens.borderFocus
        : (active ? EmberTokens.borderActive : (pointer.containsMouse ? EmberTokens.borderHover : "transparent"))
    opacity: enabled ? 1 : 0.5

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: navItem.caption !== "" ? navItem.text + ", " + navItem.caption : navItem.text
    Accessible.description: navItem.active ? "Current page" : ""
    Accessible.onPressAction: navItem.activate()
    Keys.onReturnPressed: navItem.activate()
    Keys.onEnterPressed: navItem.activate()
    Keys.onSpacePressed: navItem.activate()

    function activate() {
        if (!navItem.enabled) return
        navItem.forceActiveFocus()
        navItem.clicked()
    }

    Behavior on color {
        enabled: EmberTokens.animFast > 0 && navItem.visible
        ColorAnimation { duration: EmberTokens.animFast }
    }
    Behavior on border.color {
        enabled: EmberTokens.animFast > 0 && navItem.visible
        ColorAnimation { duration: EmberTokens.animFast }
    }

    // Restrained active marker instead of a large animated indicator.
    Rectangle {
        visible: navItem.active
        color: EmberTokens.accent
        radius: EmberTokens.radiusXs
        x: navItem.horizontal ? (navItem.width - width) / 2 : 0
        y: navItem.horizontal ? navItem.height - height : (navItem.height - height) / 2
        width: navItem.horizontal ? Math.max(18, navItem.width * 0.42) : 3
        height: navItem.horizontal ? 2 : Math.max(18, navItem.height * 0.42)
    }

    Loader {
        anchors.fill: parent
        anchors.leftMargin: EmberTokens.spaceMd
        anchors.rightMargin: EmberTokens.spaceMd
        sourceComponent: navItem.horizontal ? horizontalLabel : verticalLabel
    }

    Component {
        id: horizontalLabel
        Text {
            anchors.centerIn: parent
            text: navItem.text
            color: navItem.active ? EmberTokens.textPrimary : EmberTokens.textSecondary
            font.family: EmberTokens.fontUi
            font.pixelSize: EmberTokens.typeBody
            font.weight: navItem.active ? EmberTokens.weightDemiBold : EmberTokens.weightMedium
            elide: Text.ElideRight
            textFormat: Text.PlainText
        }
    }

    Component {
        id: verticalLabel
        ColumnLayout {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: navItem.text
                color: navItem.active ? EmberTokens.textPrimary : EmberTokens.textSecondary
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeBody
                font.weight: navItem.active ? EmberTokens.weightDemiBold : EmberTokens.weightMedium
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
            Text {
                Layout.fillWidth: true
                visible: navItem.caption !== ""
                text: navItem.caption
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: navItem.enabled
        hoverEnabled: true
        cursorShape: navItem.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: navItem.activate()
    }
}
