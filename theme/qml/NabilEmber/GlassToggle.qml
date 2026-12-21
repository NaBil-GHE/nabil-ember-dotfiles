import QtQuick

// Stateless switch: the parent owns `checked`, so bindings never break.
Item {
    id: toggle

    property bool checked: false
    property string text: ""
    property bool compact: false
    property int trackWidth: EmberTokens.toggleWidth
    property int trackHeight: EmberTokens.toggleHeight
    signal toggled(bool checked)

    implicitWidth: track.width + (text !== "" ? toggle.spacing + label.implicitWidth : 0)
    implicitHeight: Math.max(track.height, label.implicitHeight)
    opacity: enabled ? 1 : 0.5
    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
    Accessible.name: toggle.text
    Accessible.checked: toggle.checked
    Accessible.onToggleAction: toggle.activate()
    Keys.onReturnPressed: toggle.activate()
    Keys.onEnterPressed: toggle.activate()
    Keys.onSpacePressed: toggle.activate()

    function activate() {
        if (!toggle.enabled) return
        toggle.toggled(!toggle.checked)
    }

    readonly property int spacing: compact ? EmberTokens.spaceXs : EmberTokens.spaceSm

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: toggle.spacing

        Rectangle {
            id: track
            width: toggle.trackWidth
            height: toggle.trackHeight
            radius: height / 2
            color: !toggle.enabled
                ? EmberTokens.surfaceDisabled
                : (mouseArea.pressed
                    ? EmberTokens.surfacePressed
                    : (toggle.checked ? EmberTokens.surfaceSelected : EmberTokens.surfaceTrack))
            border.color: !toggle.enabled
                ? EmberTokens.borderDisabled
                : (toggle.activeFocus
                    ? EmberTokens.borderFocus
                    : (toggle.checked
                        ? EmberTokens.borderActive
                        : (mouseArea.containsMouse ? EmberTokens.borderHover : EmberTokens.borderRim)))
            border.width: toggle.activeFocus && toggle.enabled ? EmberTokens.focusRingWidth : EmberTokens.borderWidth

            Behavior on color {
                enabled: EmberTokens.animFast > 0 && toggle.visible
                ColorAnimation { duration: EmberTokens.animFast }
            }
            Behavior on border.color {
                enabled: EmberTokens.animFast > 0 && toggle.visible
                ColorAnimation { duration: EmberTokens.animFast }
            }

            Rectangle {
                width: EmberTokens.toggleKnobSize
                height: width
                radius: width / 2
                y: (parent.height - height) / 2
                x: toggle.checked ? parent.width - width - 3 : 3
                color: !toggle.enabled
                    ? EmberTokens.textDisabled
                    : (toggle.checked ? EmberTokens.accent : EmberTokens.textSecondary)
                border.color: EmberTokens.borderSubtle
                border.width: EmberTokens.borderWidth

                Behavior on x {
                    enabled: EmberTokens.animFast > 0 && toggle.visible
                    NumberAnimation { duration: EmberTokens.animFast; easing.type: Easing.OutCubic }
                }
                Behavior on color {
                    enabled: EmberTokens.animFast > 0 && toggle.visible
                    ColorAnimation { duration: EmberTokens.animFast }
                }
            }
        }

        Text {
            id: label
            anchors.verticalCenter: parent.verticalCenter
            visible: toggle.text !== ""
            text: toggle.text
            color: toggle.enabled ? EmberTokens.textPrimary : EmberTokens.textDisabled
            font.family: EmberTokens.fontUi
            font.pixelSize: toggle.compact ? EmberTokens.textSm : EmberTokens.typeBody
            font.weight: EmberTokens.weightMedium
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: toggle.enabled
        hoverEnabled: true
        cursorShape: toggle.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            toggle.forceActiveFocus()
            toggle.activate()
        }
    }
}
