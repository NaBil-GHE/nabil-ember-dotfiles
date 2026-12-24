import QtQuick
import QtQuick.Layouts
import "../NabilEmber"

Rectangle {
    id: card

    property string label: ""
    property string summary: ""
    property var details: []
    property bool selected: false
    property bool pending: false
    property bool failed: false

    signal clicked()

    readonly property color stateColor: failed
        ? EmberTokens.statusDanger
        : (pending
            ? EmberTokens.statusWarn
            : (selected ? EmberTokens.accent : EmberTokens.borderRim))
    readonly property string stateText: failed
        ? "Failed"
        : (pending
            ? "Pending"
            : (selected ? "Applied" : "Available"))
    readonly property string accessibleText: "Performance profile " + label + ", " + stateText

    implicitWidth: 280
    implicitHeight: cardColumn.implicitHeight + EmberTokens.cardPadding * 2
    radius: EmberTokens.radiusMd
    color: selected || pending || failed
        ? EmberTokens.surfaceSelected
        : (pointer.containsMouse ? EmberTokens.surfaceHover : EmberTokens.surfaceLevel1)
    border.width: activeFocus && enabled
        ? EmberTokens.focusRingWidth
        : (selected || pending || failed ? 2 : EmberTokens.borderWidth)
    border.color: activeFocus && enabled
        ? EmberTokens.borderFocus
        : (pointer.containsMouse && stateColor === EmberTokens.borderRim
            ? EmberTokens.borderHover
            : stateColor)
    opacity: enabled ? 1 : 0.55

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: accessibleText
    Accessible.description: summary
    Accessible.onPressAction: card.activate()
    Keys.onReturnPressed: card.activate()
    Keys.onEnterPressed: card.activate()
    Keys.onSpacePressed: card.activate()

    function activate() {
        if (!card.enabled) return
        card.forceActiveFocus()
        card.clicked()
    }

    Behavior on color {
        enabled: EmberTokens.animFast > 0 && card.visible
        ColorAnimation { duration: EmberTokens.animFast }
    }
    Behavior on border.color {
        enabled: EmberTokens.animFast > 0 && card.visible
        ColorAnimation { duration: EmberTokens.animFast }
    }

    ColumnLayout {
        id: cardColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: EmberTokens.cardPadding
        spacing: EmberTokens.spaceXs

        RowLayout {
            Layout.fillWidth: true
            spacing: EmberTokens.spaceSm

            Text {
                Layout.fillWidth: true
                text: card.label
                color: EmberTokens.textPrimary
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeTitle
                font.weight: EmberTokens.weightDemiBold
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }

            Text {
                text: card.stateText
                color: card.failed
                    ? EmberTokens.statusDanger
                    : (card.pending ? EmberTokens.statusWarn : (card.selected ? EmberTokens.accent : EmberTokens.textMuted))
                font.family: EmberTokens.fontMono
                font.pixelSize: EmberTokens.typeCaption
                font.weight: EmberTokens.weightMedium
                textFormat: Text.PlainText
            }
        }

        Text {
            Layout.fillWidth: true
            text: card.summary
            color: EmberTokens.textSecondary
            font.family: EmberTokens.fontUi
            font.pixelSize: EmberTokens.typeCaption
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
        }

        Repeater {
            model: card.details
            Text {
                required property string modelData
                Layout.fillWidth: true
                text: "• " + modelData
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: card.enabled
        hoverEnabled: true
        cursorShape: card.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: card.activate()
    }
}
