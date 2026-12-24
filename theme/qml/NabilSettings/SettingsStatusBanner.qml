import QtQuick
import QtQuick.Layouts
import "../NabilEmber"

GlassSurface {
    id: banner

    property string kind: "info"
    property string title: ""
    property string message: ""
    property string actionText: ""
    property bool dismissible: false
    signal actionTriggered()
    signal dismissRequested()

    readonly property color statusTone: kind === "error"
        ? EmberTokens.statusDanger
        : (kind === "warning"
            ? EmberTokens.statusWarn
            : (kind === "success" ? EmberTokens.statusOk : EmberTokens.statusInfo))
    readonly property string accessibleText: (title !== "" ? title + ". " : "") + message

    level: 1
    radius: EmberTokens.radiusMd
    showSpecular: false
    rimColor: Qt.alpha(statusTone, 0.55)
    implicitHeight: row.implicitHeight + EmberTokens.spaceMd * 2
    Accessible.role: Accessible.StaticText
    Accessible.name: accessibleText

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.margins: EmberTokens.spaceMd
        spacing: EmberTokens.spaceSm

        Rectangle {
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: 3
            width: EmberTokens.statusDotSize
            height: width
            radius: width / 2
            color: banner.statusTone
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                Layout.fillWidth: true
                visible: banner.title !== ""
                text: banner.title
                color: EmberTokens.textPrimary
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeBody
                font.weight: EmberTokens.weightDemiBold
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            Text {
                Layout.fillWidth: true
                visible: banner.message !== ""
                text: banner.message
                color: EmberTokens.textSecondary
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }
        }

        GlassButton {
            visible: banner.actionText !== ""
            text: banner.actionText
            accessibleName: banner.actionText
            compact: true
            onClicked: banner.actionTriggered()
        }

        GlassButton {
            visible: banner.dismissible
            text: "Dismiss"
            accessibleName: "Dismiss message"
            compact: true
            onClicked: banner.dismissRequested()
        }
    }
}
