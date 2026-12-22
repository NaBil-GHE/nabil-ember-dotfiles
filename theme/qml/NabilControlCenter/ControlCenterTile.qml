import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../NabilEmber"

// Compact quick-settings tile used by Ember Control Center and its preview.
GlassSurface {
    id: tile

    property string iconName: ""
    property string label: ""
    property string stateText: ""
    property bool active: false
    property bool loading: false
    property bool available: true
    signal activated()

    level: 2
    radius: EmberTokens.radiusMd
    interactive: available && !loading
    enabled: available
    selected: active
    showSpecular: !EmberTokens.lowResource
    Accessible.name: tile.accessibleName !== "" ? tile.accessibleName : (tile.label + ", " + tile.stateText)
    onClicked: tile.activated()

    implicitWidth: 140
    implicitHeight: 52

    RowLayout {
        anchors.fill: parent
        anchors.margins: EmberTokens.spaceSm
        spacing: EmberTokens.spaceSm

        Rectangle {
            Layout.preferredWidth: 24
            Layout.preferredHeight: 24
            Layout.alignment: Qt.AlignVCenter
            radius: EmberTokens.radiusSm
            color: tile.active ? EmberTokens.surfaceActive : EmberTokens.surfaceTrack
            border.color: tile.active ? EmberTokens.borderActive : EmberTokens.borderSubtle
            border.width: EmberTokens.borderWidth

            Kirigami.Icon {
                anchors.centerIn: parent
                width: 14
                height: 14
                source: tile.iconName
                color: !tile.enabled
                    ? EmberTokens.textDisabled
                    : (tile.active ? EmberTokens.accent : EmberTokens.textSecondary)
                isMask: true
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 1

            Text {
                Layout.fillWidth: true
                text: tile.label
                color: tile.enabled ? EmberTokens.textPrimary : EmberTokens.textDisabled
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeBody
                font.weight: EmberTokens.weightDemiBold
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceXs

                Rectangle {
                    Layout.preferredWidth: EmberTokens.statusDotSize
                    Layout.preferredHeight: EmberTokens.statusDotSize
                    radius: width / 2
                    color: !tile.enabled
                        ? EmberTokens.textDisabled
                        : (tile.loading
                            ? EmberTokens.statusWarn
                            : (tile.active ? EmberTokens.statusOk : EmberTokens.statusNeutral))
                    border.color: EmberTokens.borderSubtle
                    border.width: EmberTokens.borderWidth
                }

                Text {
                    Layout.fillWidth: true
                    text: tile.stateText
                    color: !tile.enabled
                        ? EmberTokens.textDisabled
                        : (tile.loading
                            ? EmberTokens.statusWarn
                            : (tile.active ? EmberTokens.accent : EmberTokens.textMuted))
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeCaption
                    font.weight: EmberTokens.weightMedium
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
            }
        }
    }
}
