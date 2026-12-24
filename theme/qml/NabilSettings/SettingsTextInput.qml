import QtQuick
import "../NabilEmber"

Rectangle {
    id: field

    property alias text: input.text
    property string placeholder: ""
    property string accessibleName: ""
    property int maximumLength: 256
    property bool invalid: false

    signal accepted()

    implicitHeight: EmberTokens.controlHeight
    implicitWidth: 220
    radius: EmberTokens.radiusSm
    color: EmberTokens.surfaceLevel1
    border.width: input.activeFocus ? EmberTokens.focusRingWidth : EmberTokens.borderWidth
    border.color: invalid
        ? EmberTokens.statusDanger
        : (input.activeFocus ? EmberTokens.borderFocus : EmberTokens.borderRim)
    opacity: enabled ? 1 : 0.55

    function forceInputFocus() {
        input.forceActiveFocus()
    }

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: EmberTokens.spaceSm
        anchors.rightMargin: EmberTokens.spaceSm
        verticalAlignment: TextInput.AlignVCenter
        text: ""
        color: EmberTokens.textPrimary
        selectionColor: EmberTokens.accent
        selectedTextColor: EmberTokens.textInverse
        font.family: EmberTokens.fontUi
        font.pixelSize: EmberTokens.typeBody
        activeFocusOnTab: true
        selectByMouse: true
        maximumLength: field.maximumLength
        Accessible.role: Accessible.EditableText
        Accessible.name: field.accessibleName !== "" ? field.accessibleName : field.placeholder
        Accessible.description: field.invalid ? "Invalid value" : ""
        onAccepted: field.accepted()
        Keys.onEscapePressed: input.focus = false
    }

    Text {
        anchors.left: input.left
        anchors.right: input.right
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text.length === 0
        text: field.placeholder
        color: EmberTokens.textMuted
        font.family: EmberTokens.fontUi
        font.pixelSize: EmberTokens.typeBody
        elide: Text.ElideRight
        textFormat: Text.PlainText
        z: -1
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        onClicked: input.forceActiveFocus()
    }
}
