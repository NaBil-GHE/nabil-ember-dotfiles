pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../NabilEmber"

Item {
    id: nav

    property var pages: []
    property string currentPage: "overview"
    property bool horizontal: false

    signal pageSelected(string id)

    implicitWidth: horizontal ? 600 : 208
    implicitHeight: horizontal ? 46 : Math.min(520, verticalLoader.item ? verticalLoader.item.contentHeight : 420)

    function activeLoader() {
        return nav.horizontal ? horizontalLoader : verticalLoader
    }

    function scrollToItem(item) {
        var loader = activeLoader()
        var view = loader.item
        if (!item || !view) return
        if (nav.horizontal) {
            if (item.x < view.contentX)
                view.contentX = Math.max(0, item.x)
            else if (item.x + item.width > view.contentX + view.width)
                view.contentX = Math.min(Math.max(0, view.contentWidth - view.width),
                    Math.max(0, item.x + item.width - view.width))
        } else {
            if (item.y < view.contentY)
                view.contentY = Math.max(0, item.y)
            else if (item.y + item.height > view.contentY + view.height)
                view.contentY = Math.min(Math.max(0, view.contentHeight - view.height),
                    Math.max(0, item.y + item.height - view.height))
        }
    }

    function ensureFocusVisible() {
        var loader = activeLoader()
        var view = loader.item
        if (!view) return
        var focused = nav.Window.activeFocusItem
        if (!focused) return
        var node = focused
        var inside = false
        while (node) {
            if (node === view.contentItem) {
                inside = true
                break
            }
            node = node.parent
        }
        if (inside) scrollToItem(focused)
    }

    function focusPage(id) {
        var loader = activeLoader()
        if (!loader.item || !loader.item.items) return false
        for (var i = 0; i < loader.item.items.length; ++i) {
            var item = loader.item.items[i]
            if (item && item.pageId === id) {
                item.forceActiveFocus()
                scrollToItem(item)
                return true
            }
        }
        return false
    }

    function focusFirst() {
        var loader = activeLoader()
        if (!loader.item || !loader.item.items) return false
        for (var i = 0; i < loader.item.items.length; ++i) {
            var item = loader.item.items[i]
            if (item && item.enabled) {
                item.forceActiveFocus()
                scrollToItem(item)
                return true
            }
        }
        return false
    }

    Connections {
        target: nav.Window.window
        function onActiveFocusItemChanged() {
            nav.ensureFocusVisible()
        }
    }

    Loader {
        id: horizontalLoader
        anchors.fill: parent
        active: nav.horizontal
        sourceComponent: horizontalNav
    }

    Loader {
        id: verticalLoader
        anchors.fill: parent
        active: !nav.horizontal
        sourceComponent: verticalNav
    }

    Component {
        id: horizontalNav

        Flickable {
            id: horizontalFlick
            property var items: []
            contentWidth: row.implicitWidth
            contentHeight: height
            clip: true
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds

            Row {
                id: row
                height: horizontalFlick.height
                spacing: EmberTokens.spaceXs

                Repeater {
                    model: nav.pages
                    SettingsNavItem {
                        required property var modelData
                        readonly property string pageId: modelData.id
                        objectName: "settingsNav_" + pageId
                        width: Math.max(96, implicitWidth)
                        height: horizontalFlick.height
                        horizontal: true
                        text: modelData.label
                        active: nav.currentPage === pageId
                        onClicked: nav.pageSelected(pageId)
                        Component.onCompleted: horizontalFlick.items.push(this)
                    }
                }
            }
        }
    }

    Component {
        id: verticalNav

        Flickable {
            id: verticalFlick
            property var items: []
            contentWidth: width
            contentHeight: column.implicitHeight
            clip: true
            flickableDirection: Flickable.VerticalFlick
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: column
                width: verticalFlick.width
                spacing: EmberTokens.spaceXs

                Repeater {
                    model: nav.pages
                    SettingsNavItem {
                        required property var modelData
                        readonly property string pageId: modelData.id
                        objectName: "settingsNav_" + pageId
                        width: column.width
                        text: modelData.label
                        caption: modelData.caption
                        active: nav.currentPage === pageId
                        onClicked: nav.pageSelected(pageId)
                        Component.onCompleted: verticalFlick.items.push(this)
                    }
                }
            }
        }
    }
}
