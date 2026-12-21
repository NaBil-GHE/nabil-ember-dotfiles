import QtQuick
import QtQuick.Layouts

RowLayout {
    id: header

    property string text: ""
    property string caption: ""
    property bool accent: false
    property bool uppercase: false
    property int titleSize: EmberTokens.typeHeading
    property real tracking: accent ? EmberTokens.trackingWide : EmberTokens.trackingTight

    spacing: EmberTokens.spaceSm

    Text {
        Layout.fillWidth: true
        text: header.uppercase ? header.text.toUpperCase() : header.text
        color: header.accent ? EmberTokens.accent : EmberTokens.textPrimary
        font.family: EmberTokens.fontUi
        font.pixelSize: header.titleSize
        font.weight: EmberTokens.weightDemiBold
        font.letterSpacing: header.tracking
        elide: Text.ElideRight
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }

    Text {
        visible: header.caption !== ""
        text: header.caption
        color: EmberTokens.textMuted
        font.family: EmberTokens.fontMono
        font.pixelSize: EmberTokens.typeCaption
        elide: Text.ElideRight
    }
}
