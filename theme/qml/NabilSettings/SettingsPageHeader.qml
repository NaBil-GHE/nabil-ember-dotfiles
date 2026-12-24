import QtQuick
import QtQuick.Layouts
import "../NabilEmber"

ColumnLayout {
    id: header

    property string title: ""
    property string description: ""
    property string caption: ""

    Layout.fillWidth: true
    spacing: EmberTokens.spaceXs

    RowLayout {
        Layout.fillWidth: true
        spacing: EmberTokens.spaceSm

        Text {
            Layout.fillWidth: true
            text: header.title
            color: EmberTokens.textPrimary
            font.family: EmberTokens.fontUi
            font.pixelSize: EmberTokens.typeHeading
            font.weight: EmberTokens.weightDemiBold
            font.letterSpacing: EmberTokens.trackingTight
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            Accessible.role: Accessible.StaticText
            Accessible.name: header.title
        }

        Text {
            visible: header.caption !== ""
            text: header.caption
            color: EmberTokens.textMuted
            font.family: EmberTokens.fontMono
            font.pixelSize: EmberTokens.typeCaption
            textFormat: Text.PlainText
        }
    }

    Text {
        Layout.fillWidth: true
        visible: header.description !== ""
        text: header.description
        color: EmberTokens.textMuted
        font.family: EmberTokens.fontUi
        font.pixelSize: EmberTokens.typeBody
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        Accessible.role: Accessible.StaticText
        Accessible.name: header.description
    }
}
