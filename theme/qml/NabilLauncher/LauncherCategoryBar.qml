pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../NabilEmber"

// Horizontally scrollable category filters. Only categories offered by the
// controller are rendered; unavailable providers are never exposed.
Item {
    id: bar

    property var categories: []
    property string currentCategory: "all"
    signal categorySelected(string id)

    implicitHeight: EmberTokens.pillHeight + 4

    function visibleCategories() {
        const list = []
        if (!Array.isArray(bar.categories))
            return list
        for (let i = 0; i < bar.categories.length; ++i) {
            const category = bar.categories[i]
            if (category && category.available !== false)
                list.push(category)
        }
        return list
    }

    Flickable {
        id: flick
        anchors.fill: parent
        contentWidth: row.implicitWidth
        contentHeight: height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentWidth > width
        flickableDirection: Flickable.HorizontalFlick

        RowLayout {
            id: row
            height: flick.height
            spacing: EmberTokens.spaceXs

            Repeater {
                model: bar.visibleCategories()

                delegate: Rectangle {
                    id: chip
                    required property var modelData
                    readonly property bool selected: bar.currentCategory === modelData.id
                    readonly property string label: modelData.label || modelData.id
                    readonly property string countText: modelData.count !== undefined
                        && modelData.count !== null
                        && modelData.showCount !== false
                        ? "  " + modelData.count
                        : ""

                    Layout.preferredHeight: EmberTokens.pillHeight
                    implicitWidth: Math.max(64, chipLabel.implicitWidth + EmberTokens.spaceLg * 2)
                    radius: EmberTokens.radiusPill
                    color: chip.selected
                        ? EmberTokens.surfaceSelected
                        : (chipMouse.containsMouse ? EmberTokens.surfaceHover : EmberTokens.surfaceLevel2)
                    border.width: chip.activeFocus || chip.selected
                        ? (chip.activeFocus ? EmberTokens.focusRingWidth : EmberTokens.borderWidth)
                        : EmberTokens.borderWidth
                    border.color: chip.activeFocus
                        ? EmberTokens.borderFocus
                        : (chip.selected ? EmberTokens.borderActive : EmberTokens.borderRim)
                    activeFocusOnTab: true
                    Accessible.role: Accessible.PageTab
                    Accessible.name: chip.label + (chip.countText !== "" ? chip.countText : "")
                    Accessible.selected: chip.selected
                    Accessible.onPressAction: bar.categorySelected(chip.modelData.id)

                    Keys.onReturnPressed: bar.categorySelected(chip.modelData.id)
                    Keys.onEnterPressed: bar.categorySelected(chip.modelData.id)
                    Keys.onSpacePressed: bar.categorySelected(chip.modelData.id)
                    Keys.onLeftPressed: bar.stepCategory(-1)
                    Keys.onRightPressed: bar.stepCategory(1)

                    Text {
                        id: chipLabel
                        anchors.centerIn: parent
                        width: parent.width - EmberTokens.spaceMd * 2
                        text: chip.label + chip.countText
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                        color: chip.selected ? EmberTokens.textPrimary : EmberTokens.textSecondary
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.textSm
                        font.weight: chip.selected ? EmberTokens.weightDemiBold : EmberTokens.weightMedium
                    }

                    MouseArea {
                        id: chipMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            chip.forceActiveFocus()
                            bar.categorySelected(chip.modelData.id)
                        }
                    }
                }
            }
        }
    }

    function stepCategory(direction) {
        const list = visibleCategories()
        if (list.length === 0) return
        let index = 0
        for (let i = 0; i < list.length; ++i) {
            if (list[i].id === bar.currentCategory) {
                index = i
                break
            }
        }
        index = (index + direction + list.length) % list.length
        bar.categorySelected(list[index].id)
    }
}
