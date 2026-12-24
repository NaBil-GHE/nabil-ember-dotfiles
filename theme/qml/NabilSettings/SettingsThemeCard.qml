pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../NabilEmber"

Rectangle {
    id: card

    property string themeId: "ember"
    property string label: ""
    property var paletteMap: ({})
    property bool selected: false
    property bool pending: false
    property bool failed: false

    signal clicked()

    readonly property var pal: paletteMap && paletteMap.background ? paletteMap
        : EmberTokens.themePalette(themeId)
    readonly property color stateColor: failed
        ? EmberTokens.statusDanger
        : (pending
            ? EmberTokens.statusWarn
            : (selected ? pal.accent : EmberTokens.borderRim))
    readonly property string stateText: failed
        ? "Failed"
        : (pending
            ? "Pending"
            : (selected ? "Applied" : "Available"))
    readonly property string accessibleText: "Theme " + label + ", " + stateText

    implicitWidth: 200
    implicitHeight: 174
    radius: EmberTokens.radiusMd
    color: pal.background
    border.width: card.activeFocus && card.enabled
        ? EmberTokens.focusRingWidth
        : (selected || pending || failed ? 2 : EmberTokens.borderWidth)
    border.color: card.activeFocus && card.enabled
        ? EmberTokens.borderFocus
        : (pointer.containsMouse && !card.selected && !card.pending && !card.failed
            ? EmberTokens.borderHover
            : stateColor)
    opacity: enabled ? 1 : 0.55
    clip: true

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: accessibleText
    Accessible.description: selected ? "Currently applied theme" : (pending ? "Pending theme, apply to use it" : "")
    Accessible.onPressAction: if (card.enabled) card.clicked()
    Keys.onReturnPressed: if (card.enabled) card.clicked()
    Keys.onEnterPressed: if (card.enabled) card.clicked()
    Keys.onSpacePressed: if (card.enabled) card.clicked()

    Behavior on border.color {
        enabled: EmberTokens.animFast > 0 && card.visible
        ColorAnimation { duration: EmberTokens.animFast }
    }

    // Palette preview drawn strictly from EmberTokens.themePalettes data.
    Rectangle {
        id: preview
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: EmberTokens.spaceSm
        height: 82
        radius: EmberTokens.radiusSm
        color: Qt.alpha(card.pal.deep, 0.38)
        border.color: Qt.alpha(card.pal.accent, 0.45)
        border.width: EmberTokens.borderWidth
        clip: true

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 20
            color: Qt.alpha(card.pal.deep, 0.85)

            Row {
                anchors.left: parent.left
                anchors.leftMargin: EmberTokens.spaceSm
                anchors.verticalCenter: parent.verticalCenter
                spacing: EmberTokens.spaceXs
                Rectangle { width: 7; height: 7; radius: 3.5; color: card.pal.accent }
                Rectangle { width: 34; height: 4; radius: 2; color: card.pal.secondary }
            }
        }

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: 30
            anchors.leftMargin: EmberTokens.spaceSm
            anchors.rightMargin: EmberTokens.spaceSm
            spacing: 6

            Row {
                spacing: 5
                Rectangle { width: 66; height: 8; radius: 4; color: card.pal.accent }
                Rectangle { width: 28; height: 8; radius: 4; color: card.pal.secondary }
                Rectangle { width: 18; height: 8; radius: 4; color: card.pal.deep }
            }
            Row {
                spacing: 5
                Rectangle { width: 46; height: 12; radius: 4; color: Qt.alpha(card.pal.accent, 0.35) }
                Rectangle { width: 46; height: 12; radius: 4; color: Qt.alpha(card.pal.secondary, 0.3) }
                Rectangle { width: 46; height: 12; radius: 4; color: Qt.alpha(card.pal.deep, 0.7) }
            }
            Row {
                spacing: 4
                Rectangle { width: 8; height: 8; radius: 4; color: card.pal.statusOk }
                Rectangle { width: 8; height: 8; radius: 4; color: card.pal.statusWarn }
                Rectangle { width: 8; height: 8; radius: 4; color: card.pal.statusDanger }
                Rectangle { width: 8; height: 8; radius: 4; color: card.pal.accent }
            }
        }
    }

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: EmberTokens.spaceSm
        spacing: 2

        RowLayout {
            Layout.fillWidth: true
            spacing: EmberTokens.spaceXs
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
                    : (card.pending
                        ? EmberTokens.statusWarn
                        : (card.selected ? card.pal.accent : EmberTokens.textMuted))
                font.family: EmberTokens.fontMono
                font.pixelSize: EmberTokens.typeCaption
                font.weight: EmberTokens.weightMedium
                textFormat: Text.PlainText
            }
        }

        Row {
            spacing: EmberTokens.spaceXs
            Repeater {
                model: ["accent", "secondary", "deep", "background"]
                Rectangle {
                    id: swatch
                    required property string modelData
                    width: 13
                    height: 13
                    radius: 4
                    color: card.pal[swatch.modelData]
                    border.color: Qt.alpha("#FFFFFF", 0.24)
                    border.width: 1
                }
            }
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: card.enabled
        hoverEnabled: true
        cursorShape: card.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (!card.enabled) return
            card.forceActiveFocus()
            card.clicked()
        }
    }
}
