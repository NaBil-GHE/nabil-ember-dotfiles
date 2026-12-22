import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../NabilEmber"

// Compact appearance card with a live palette preview and explicit active marker.
GlassSurface {
    id: card

    property string themeId: "ember"
    property string label: "Ember"
    property bool pending: false
    property bool interactiveEnabled: true
    signal activated()

    readonly property var previewPalette: EmberTokens.themePalette(themeId)

    level: 2
    radius: EmberTokens.radiusSm
    interactive: interactiveEnabled
    rimColor: pending ? EmberTokens.borderHover : EmberTokens.borderRim
    showSpecular: !EmberTokens.lowResource
    Accessible.name: label + " theme" + (selected ? ", active" : (pending ? ", applying" : ""))
    onClicked: card.activated()

    implicitWidth: 76
    implicitHeight: 54

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: EmberTokens.spaceSm
        spacing: EmberTokens.spaceXs

        RowLayout {
            Layout.fillWidth: true
            spacing: EmberTokens.spaceXs

            Rectangle {
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20
                radius: EmberTokens.radiusXs + 1
                color: card.previewPalette.background
                border.color: EmberTokens.borderRim
                border.width: EmberTokens.borderWidth

                Rectangle {
                    width: 8
                    height: 8
                    radius: 2
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 2
                    color: card.previewPalette.secondary
                }

                Rectangle {
                    width: 8
                    height: 8
                    radius: 2
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.margins: 2
                    color: card.previewPalette.accent
                }
            }

            Item { Layout.fillWidth: true }

            Kirigami.Icon {
                Layout.preferredWidth: 12
                Layout.preferredHeight: 12
                visible: card.selected
                source: "object-select"
                color: EmberTokens.accent
                isMask: true
            }
        }

        Text {
            Layout.fillWidth: true
            text: card.pending ? card.label + "…" : card.label
            color: card.pending
                ? EmberTokens.statusWarn
                : (!card.interactiveEnabled
                    ? EmberTokens.textMuted
                    : (card.selected ? EmberTokens.accent : EmberTokens.textSecondary))
            font.family: EmberTokens.fontUi
            font.pixelSize: EmberTokens.typeCaption
            font.weight: card.selected ? EmberTokens.weightDemiBold : EmberTokens.weightMedium
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
        }
    }
}
