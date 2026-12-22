import QtQuick

Row {
    id: indicator

    property string status: "neutral"
    property string text: ""
    property string accessibleName: ""
    property bool showDot: true
    property real maxTextWidth: 0
    property int dotSize: EmberTokens.statusDotSize
    property color dotColor: EmberTokens.statusColor(status)

    spacing: EmberTokens.spaceXs

    Rectangle {
        width: indicator.dotSize
        height: indicator.dotSize
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        visible: indicator.showDot
        color: indicator.enabled ? indicator.dotColor : EmberTokens.textDisabled
        border.color: EmberTokens.borderSubtle
        border.width: EmberTokens.borderWidth

        Behavior on color {
            enabled: EmberTokens.animFast > 0 && indicator.visible
            ColorAnimation { duration: EmberTokens.animFast }
        }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: indicator.text !== ""
        width: indicator.maxTextWidth > 0 ? Math.min(implicitWidth, indicator.maxTextWidth) : implicitWidth
        text: indicator.text
        color: indicator.enabled ? EmberTokens.textSecondary : EmberTokens.textDisabled
        font.family: EmberTokens.fontMono
        font.pixelSize: EmberTokens.typeMetricCompact
        font.weight: EmberTokens.weightMedium
        elide: Text.ElideRight
    }

    Accessible.role: Accessible.StaticText
    Accessible.name: indicator.accessibleName !== "" ? indicator.accessibleName : (indicator.text !== "" ? indicator.text : indicator.status)
}
