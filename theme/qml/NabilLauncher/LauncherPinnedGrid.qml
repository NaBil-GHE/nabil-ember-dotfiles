pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../NabilEmber"

// Bounded pinned-app grid. Unavailable pinned entries remain visible so the
// user can unpin them instead of leaving stale shortcuts behind.
Item {
    id: gridRoot

    property var items: []
    signal activated(var item)
    signal unpinRequested(var item)

    readonly property int columns: Math.max(1, Math.floor(Math.max(1, width) / 112))
    readonly property int tileHeight: 58
    readonly property int spacing: EmberTokens.spaceXs
    readonly property int rowCount: items && items.length > 0 ? Math.ceil(items.length / columns) : 0
    readonly property int visibleRows: Math.min(rowCount, 2)

    implicitHeight: visibleRows > 0
        ? visibleRows * tileHeight + Math.max(0, visibleRows - 1) * spacing
        : 0
    height: implicitHeight
    clip: true

    GridView {
        id: grid
        anchors.fill: parent
        cellWidth: gridRoot.width / gridRoot.columns
        cellHeight: gridRoot.tileHeight + gridRoot.spacing
        rightMargin: 0
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        interactive: contentHeight > height
        flow: GridView.FlowLeftToRight
        model: Array.isArray(gridRoot.items) ? gridRoot.items : []

        delegate: Item {
            id: tile
            required property var modelData
            required property int index
            readonly property bool unavailable: modelData.unavailable === true
            readonly property string title: String(modelData.title || modelData.name || "Unavailable app")

            width: grid.cellWidth
            height: gridRoot.tileHeight
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: tile.title + (tile.unavailable ? ", unavailable" : "")
            Accessible.description: tile.unavailable
                ? "Right-click or press unpin to remove"
                : "Launch from pinned apps"
            Accessible.onPressAction: {
                if (tile.unavailable) gridRoot.unpinRequested(tile.modelData)
                else gridRoot.activated(tile.modelData)
            }
            Keys.onReturnPressed: {
                if (tile.unavailable) {
                    return
                }
                gridRoot.activated(tile.modelData)
            }
            Keys.onEnterPressed: {
                if (tile.unavailable) {
                    return
                }
                gridRoot.activated(tile.modelData)
            }
            Keys.onSpacePressed: {
                if (tile.unavailable) {
                    return
                }
                gridRoot.activated(tile.modelData)
            }

            Rectangle {
                id: tileSurface
                anchors.fill: parent
                anchors.rightMargin: gridRoot.spacing
                radius: EmberTokens.radiusSm
                color: !tile.unavailable && tileMouse.containsMouse
                    ? EmberTokens.surfaceHover
                    : EmberTokens.surfaceLevel2
                border.width: tile.activeFocus
                    ? EmberTokens.focusRingWidth
                    : (tileMouse.containsMouse ? EmberTokens.borderWidth : 0)
                border.color: tile.activeFocus
                    ? EmberTokens.borderFocus
                    : EmberTokens.borderHover
                opacity: tile.unavailable ? 0.58 : 1

                Behavior on color {
                    enabled: EmberTokens.animFast > 0 && tile.visible
                    ColorAnimation { duration: EmberTokens.animFast }
                }

                MouseArea {
                    id: tileMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: tile.unavailable ? Qt.ArrowCursor : Qt.PointingHandCursor
                    onClicked: (mouse) => {
                        tile.forceActiveFocus()
                        if (mouse.button === Qt.RightButton || tile.unavailable) {
                            gridRoot.unpinRequested(tile.modelData)
                            return
                        }
                        gridRoot.activated(tile.modelData)
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: EmberTokens.spaceSm
                    anchors.rightMargin: EmberTokens.spaceXs
                    spacing: EmberTokens.spaceSm

                    Kirigami.Icon {
                        Layout.preferredWidth: 24
                        Layout.preferredHeight: 24
                        Layout.alignment: Qt.AlignVCenter
                        source: tile.modelData.icon || "application-x-executable"
                        fallback: "application-x-executable"
                        animated: false
                        opacity: tile.unavailable ? 0.5 : 1
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 0

                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: tile.title
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            color: tile.unavailable ? EmberTokens.textDisabled : EmberTokens.textSecondary
                            font.family: EmberTokens.fontUi
                            font.pixelSize: EmberTokens.textSm
                            font.weight: EmberTokens.weightMedium
                        }

                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            visible: tile.unavailable
                            text: "Unavailable — right-click to remove"
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            color: EmberTokens.textDisabled
                            font.family: EmberTokens.fontUi
                            font.pixelSize: EmberTokens.textXs
                        }
                    }

                    EmberCompactButton {
                        visible: !tile.unavailable && tileMouse.containsMouse
                        text: "×"
                        accessibleName: "Unpin " + tile.title
                        minWidth: 22
                        minHeight: 22
                        focus: false
                        activeFocusOnTab: false
                        textColor: EmberTokens.textMuted
                        onClicked: gridRoot.unpinRequested(tile.modelData)
                    }
                }
            }
        }
    }
}
