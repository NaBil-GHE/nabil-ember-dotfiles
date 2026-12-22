pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../NabilEmber"

// Pure presentation for Ember Smart Launcher v2. Discovery, ranking, provider
// availability, persistence and launch execution live in the Plasmoid
// controller so this panel also runs with mock fixtures in the gallery.
GlassSurface {
    id: panel

    property bool active: true
    property string query: ""
    property string category: "all"
    property var categories: []
    property var results: []
    property var pinnedItems: []
    property var recentItems: []
    property string recentMode: "recent"
    property bool historyEnabled: true
    property bool loading: false
    property string errorText: ""
    property string noticeText: ""
    property bool noticeIsError: false
    property int selectedIndex: 0

    readonly property bool searching: query.trim().length > 0
    readonly property bool narrow: width < 380
    readonly property var visibleCategories: {
        const list = []
        if (Array.isArray(categories)) {
            for (let i = 0; i < categories.length; ++i) {
                const categoryItem = categories[i]
                if (categoryItem && categoryItem.available !== false)
                    list.push(categoryItem)
            }
        }
        return list
    }
    readonly property string currentCategoryLabel: {
        for (let i = 0; i < visibleCategories.length; ++i) {
            if (visibleCategories[i].id === category)
                return String(visibleCategories[i].label || category)
        }
        return category === "all" ? "All" : category
    }
    readonly property string searchPlaceholder: {
        const names = []
        const order = ["apps", "actions", "files", "settings"]
        for (let o = 0; o < order.length; ++o) {
            for (let i = 0; i < visibleCategories.length; ++i) {
                if (visibleCategories[i].id === order[o]) {
                    names.push(order[o])
                    break
                }
            }
        }
        if (names.length === 0) return "Search applications…"
        if (names.length === 1) return "Search " + names[0] + "…"
        const last = names.pop()
        return "Search " + names.join(", ") + " and " + last + "…"
    }
    readonly property string resultCaption: searching
        ? (results.length === 1 ? "1 match" : results.length + " matches")
        : (currentCategoryLabel + " · " + results.length)
    readonly property bool showPinnedSection: !searching && pinnedItems.length > 0
    readonly property bool showRecentSection: !searching
    readonly property bool showBrowseExtras: !searching && results.length > 0
        && (showPinnedSection || showRecentSection)
    readonly property bool showEmptyState: !loading && errorText === ""
        && results.length === 0

    property var pendingConfirmItem: null

    signal queryEdited(string text)
    signal categorySelected(string id)
    signal itemActivated(var item)
    signal pinToggled(var item)
    signal recentModeSelected(string mode)
    signal clearHistoryRequested()
    signal historyEnabledToggled(bool enabled)
    signal retryRequested()
    signal closeRequested()

    function focusSearch() {
        searchBar.focusInput()
    }

    function queryEditRequested(text) {
        panel.queryEdited(text)
    }

    function resetSelection() {
        panel.selectedIndex = panel.results.length > 0 ? 0 : -1
        if (resultsList.count > 0)
            resultsList.positionViewAtBeginning()
    }

    function selectResult(index) {
        if (panel.results.length === 0) {
            panel.selectedIndex = -1
            return
        }
        const clamped = Math.max(0, Math.min(panel.results.length - 1, index))
        panel.selectedIndex = clamped
        resultsList.positionViewAtIndex(clamped, ListView.Contain)
    }

    function moveSelection(delta) {
        if (panel.results.length === 0) return
        const current = panel.selectedIndex < 0 ? 0 : panel.selectedIndex
        panel.selectResult(Math.max(0, Math.min(panel.results.length - 1, current + delta)))
    }

    function currentResult() {
        if (panel.selectedIndex < 0 || panel.selectedIndex >= panel.results.length)
            return null
        return panel.results[panel.selectedIndex]
    }

    function activateItem(item) {
        if (!item || item.unavailable === true) return
        if (item.confirm === true) {
            panel.pendingConfirmItem = item
            panel.focusSearch()
            return
        }
        panel.itemActivated(item)
    }

    function confirmPending() {
        const item = panel.pendingConfirmItem
        panel.pendingConfirmItem = null
        if (item && item.unavailable !== true)
            panel.itemActivated(item)
    }

    function cancelPending() {
        panel.pendingConfirmItem = null
        panel.focusSearch()
    }

    function activateSelected() {
        if (panel.pendingConfirmItem) {
            panel.confirmPending()
            return
        }
        const item = panel.currentResult()
        if (item) panel.activateItem(item)
    }

    function handleEscape() {
        if (panel.pendingConfirmItem) {
            panel.cancelPending()
            return
        }
        if (panel.query.length > 0) {
            panel.queryEdited("")
            panel.focusSearch()
        } else {
            panel.closeRequested()
        }
    }

    function stepCategory(direction) {
        if (panel.visibleCategories.length === 0) return
        let index = 0
        for (let i = 0; i < panel.visibleCategories.length; ++i) {
            if (panel.visibleCategories[i].id === panel.category) {
                index = i
                break
            }
        }
        index = (index + direction + panel.visibleCategories.length) % panel.visibleCategories.length
        panel.categorySelected(panel.visibleCategories[index].id)
        panel.focusSearch()
    }

    onQueryChanged: {
        panel.pendingConfirmItem = null
        panel.resetSelection()
    }
    onCategoryChanged: panel.resetSelection()
    onResultsChanged: {
        if (panel.results.length === 0)
            panel.selectedIndex = -1
        else if (panel.selectedIndex < 0)
            panel.selectedIndex = 0
        else if (panel.selectedIndex >= panel.results.length)
            panel.selectedIndex = panel.results.length - 1
    }
    onSelectedIndexChanged: {
        if (panel.selectedIndex >= 0)
            Qt.callLater(function() {
                if (resultsList.count <= panel.selectedIndex) return
                if (panel.selectedIndex === 0 && panel.showBrowseExtras) {
                    // Keep the pinned/recent header in view when browse
                    // selection starts at the first ranked result.
                    resultsList.positionViewAtBeginning()
                } else {
                    resultsList.positionViewAtIndex(panel.selectedIndex, ListView.Contain)
                }
            })
    }
    onActiveChanged: {
        if (active) {
            panel.pendingConfirmItem = null
            Qt.callLater(panel.focusSearch)
        }
    }
    Component.onCompleted: {
        if (active) Qt.callLater(panel.focusSearch)
    }
    Keys.onEscapePressed: function(event) {
        event.accepted = true
        panel.handleEscape()
    }

    implicitWidth: 432
    implicitHeight: 560
    radius: EmberTokens.radiusLg
    clip: true
    Accessible.role: Accessible.Dialog
    Accessible.name: "Ember Launcher"

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: EmberTokens.popupPadding
        spacing: EmberTokens.spaceSm + 2

        // Ember header
        RowLayout {
            Layout.fillWidth: true
            spacing: EmberTokens.spaceSm + 2

            Rectangle {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                radius: EmberTokens.radiusSm
                color: EmberTokens.deepRed
                border.width: EmberTokens.borderWidth
                border.color: EmberTokens.borderRim

                Text {
                    anchors.centerIn: parent
                    text: "N"
                    color: EmberTokens.textPrimary
                    font.family: EmberTokens.fontUi
                    font.pixelSize: 18
                    font.weight: EmberTokens.weightBold
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    text: "Ember Launcher"
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    color: EmberTokens.textPrimary
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeTitle + 1
                    font.weight: EmberTokens.weightDemiBold
                }

                Text {
                    Layout.fillWidth: true
                    text: panel.searching ? "Smart search" : "Pinned, recent and all applications"
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    color: EmberTokens.textMuted
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeCaption
                }
            }

            GlassPill {
                Layout.preferredHeight: 24
                Layout.preferredWidth: 42
                level: 2
                Text {
                    anchors.centerIn: parent
                    text: "ESC"
                    color: EmberTokens.textMuted
                    font.family: EmberTokens.fontMono
                    font.pixelSize: EmberTokens.textXs
                    font.weight: EmberTokens.weightDemiBold
                }
            }
        }

        LauncherSearchBar {
            id: searchBar
            Layout.fillWidth: true
            text: panel.query
            placeholderText: panel.searchPlaceholder
            resultCount: panel.results.length
            onQueryEdited: (text) => {
                panel.pendingConfirmItem = null
                panel.queryEdited(text)
            }
            onClearRequested: {
                panel.queryEdited("")
                panel.focusSearch()
            }
            onAccepted: panel.activateSelected()
            onEscapePressed: panel.handleEscape()
            onUpPressed: panel.moveSelection(-1)
            onDownPressed: panel.moveSelection(1)
            onTabPressed: (backwards) => panel.stepCategory(backwards ? -1 : 1)
            onPinShortcutPressed: {
                const item = panel.currentResult()
                if (item && item.unavailable !== true && item.category !== "files"
                        && item.category !== "settings")
                    panel.pinToggled(item)
            }
        }

        LauncherCategoryBar {
            Layout.fillWidth: true
            categories: panel.categories
            currentCategory: panel.category
            onCategorySelected: (id) => {
                panel.categorySelected(id)
                panel.focusSearch()
            }
        }

        GlassDivider { Layout.fillWidth: true }

        RowLayout {
            Layout.fillWidth: true
            spacing: EmberTokens.spaceSm

            Text {
                text: panel.searching ? "Results" : panel.currentCategoryLabel
                color: EmberTokens.textSecondary
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.textSm
                font.weight: EmberTokens.weightDemiBold
            }

            Text {
                Layout.fillWidth: true
                text: panel.resultCaption
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignRight
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
            }
        }

        // Ranked results with lazy delegates. Pinned/recent extras live in the
        // ListView header so short popups scroll the whole viewport instead of
        // clipping fixed sections.
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 96

            ListView {
                id: resultsList
                anchors.fill: parent
                visible: !panel.loading && panel.errorText === ""
                    && (panel.results.length > 0 || panel.showBrowseExtras)
                model: panel.results
                spacing: 2
                clip: true
                cacheBuffer: 240
                boundsBehavior: Flickable.StopAtBounds
                keyNavigationEnabled: false
                Accessible.role: Accessible.List
                Accessible.name: "Launcher results"

                // The pinned/recent header grows after its responsive grid is
                // laid out. Keep the browse view anchored at the top when the
                // header changes so pinned/recent items are visible on open.
                onOriginYChanged: {
                    if (!panel.searching && panel.showBrowseExtras && panel.selectedIndex === 0)
                        contentY = originY
                }

                header: Item {
                    width: resultsList.width
                    height: panel.showBrowseExtras ? headerColumn.implicitHeight : 0
                    implicitHeight: height
                    visible: panel.showBrowseExtras

                    ColumnLayout {
                        id: headerColumn
                        width: parent.width
                        visible: panel.showBrowseExtras
                        spacing: EmberTokens.spaceSm

                        // Pinned grid
                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: panel.showPinnedSection
                            spacing: EmberTokens.spaceXs

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: EmberTokens.spaceSm

                                Text {
                                    text: "Pinned"
                                    color: EmberTokens.textSecondary
                                    font.family: EmberTokens.fontUi
                                    font.pixelSize: EmberTokens.textSm
                                    font.weight: EmberTokens.weightDemiBold
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: "Right-click to unpin"
                                    elide: Text.ElideRight
                                    horizontalAlignment: Text.AlignRight
                                    color: EmberTokens.textMuted
                                    font.family: EmberTokens.fontUi
                                    font.pixelSize: EmberTokens.textXs
                                }
                            }

                            LauncherPinnedGrid {
                                Layout.fillWidth: true
                                items: panel.pinnedItems
                                onActivated: (item) => panel.activateItem(item)
                                onUnpinRequested: (item) => panel.pinToggled(item)
                            }
                        }

                        // Recent / frequent chips
                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: panel.showRecentSection
                            spacing: EmberTokens.spaceXs

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: EmberTokens.spaceXs

                                Text {
                                    text: panel.recentMode === "frequent" ? "Frequent" : "Recent"
                                    color: EmberTokens.textSecondary
                                    font.family: EmberTokens.fontUi
                                    font.pixelSize: EmberTokens.textSm
                                    font.weight: EmberTokens.weightDemiBold
                                }

                                Item { Layout.fillWidth: true }

                                EmberCompactButton {
                                    text: "Recent"
                                    accessibleName: "Show recent apps"
                                    active: panel.recentMode !== "frequent"
                                    focus: false
                                    activeFocusOnTab: false
                                    onClicked: panel.recentModeSelected("recent")
                                }
                                EmberCompactButton {
                                    text: "Frequent"
                                    accessibleName: "Show frequent apps"
                                    active: panel.recentMode === "frequent"
                                    focus: false
                                    activeFocusOnTab: false
                                    onClicked: panel.recentModeSelected("frequent")
                                }
                                EmberCompactButton {
                                    visible: panel.historyEnabled && panel.recentItems.length > 0
                                    text: "Clear"
                                    accessibleName: "Clear launch history"
                                    focus: false
                                    activeFocusOnTab: false
                                    textColor: EmberTokens.textMuted
                                    onClicked: panel.clearHistoryRequested()
                                }
                                EmberCompactButton {
                                    text: panel.historyEnabled ? "On" : "Off"
                                    accessibleName: panel.historyEnabled ? "Disable launch history" : "Enable launch history"
                                    active: panel.historyEnabled
                                    focus: false
                                    activeFocusOnTab: false
                                    onClicked: panel.historyEnabledToggled(!panel.historyEnabled)
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: !panel.historyEnabled
                                text: "Launch history is disabled. Only apps launched from Ember Launcher are tracked, stored locally."
                                wrapMode: Text.Wrap
                                color: EmberTokens.textMuted
                                font.family: EmberTokens.fontUi
                                font.pixelSize: EmberTokens.typeCaption
                            }

                            Flickable {
                                Layout.fillWidth: true
                                visible: panel.historyEnabled && panel.recentItems.length > 0
                                implicitHeight: 38
                                height: 38
                                contentWidth: recentRow.implicitWidth
                                contentHeight: height
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds
                                interactive: contentWidth > width
                                flickableDirection: Flickable.HorizontalFlick

                                RowLayout {
                                    id: recentRow
                                    height: parent.height
                                    spacing: EmberTokens.spaceXs

                                    Repeater {
                                        model: panel.historyEnabled && panel.recentItems.length > 0
                                            ? panel.recentItems
                                            : []

                                        delegate: Rectangle {
                                            id: recentChip
                                            required property var modelData
                                            readonly property string title: String(modelData.title || modelData.name || "Unavailable app")

                                            Layout.preferredHeight: 34
                                            implicitWidth: Math.min(190, Math.max(88, chipTitle.implicitWidth + 54))
                                            radius: EmberTokens.radiusSm
                                            color: recentMouse.containsMouse
                                                ? EmberTokens.surfaceHover
                                                : EmberTokens.surfaceLevel2
                                            border.width: recentChip.activeFocus
                                                ? EmberTokens.focusRingWidth
                                                : EmberTokens.borderWidth
                                            border.color: recentChip.activeFocus
                                                ? EmberTokens.borderFocus
                                                : (recentMouse.containsMouse
                                                    ? EmberTokens.borderHover
                                                    : EmberTokens.borderSubtle)
                                            opacity: modelData.unavailable === true ? 0.55 : 1
                                            activeFocusOnTab: true
                                            Accessible.role: Accessible.Button
                                            Accessible.name: recentChip.title
                                                + (modelData.unavailable === true ? ", unavailable" : "")
                                            Accessible.onPressAction: if (recentChip.modelData.unavailable !== true)
                                                panel.activateItem(recentChip.modelData)
                                            Keys.onReturnPressed: if (recentChip.modelData.unavailable !== true)
                                                panel.activateItem(recentChip.modelData)
                                            Keys.onEnterPressed: if (recentChip.modelData.unavailable !== true)
                                                panel.activateItem(recentChip.modelData)
                                            Keys.onSpacePressed: if (recentChip.modelData.unavailable !== true)
                                                panel.activateItem(recentChip.modelData)

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: EmberTokens.spaceXs + 2
                                                anchors.rightMargin: EmberTokens.spaceSm
                                                spacing: EmberTokens.spaceXs + 1

                                                Kirigami.Icon {
                                                    Layout.preferredWidth: 20
                                                    Layout.preferredHeight: 20
                                                    source: recentChip.modelData.icon || "application-x-executable"
                                                    fallback: "application-x-executable"
                                                    animated: false
                                                }

                                                Text {
                                                    id: chipTitle
                                                    Layout.fillWidth: true
                                                    Layout.minimumWidth: 0
                                                    text: recentChip.title
                                                    elide: Text.ElideRight
                                                    maximumLineCount: 1
                                                    color: EmberTokens.textSecondary
                                                    font.family: EmberTokens.fontUi
                                                    font.pixelSize: EmberTokens.textSm
                                                    font.weight: EmberTokens.weightMedium
                                                }
                                            }

                                            MouseArea {
                                                id: recentMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                                cursorShape: recentChip.modelData.unavailable === true
                                                    ? Qt.ArrowCursor
                                                    : Qt.PointingHandCursor
                                                onClicked: (mouse) => {
                                                    recentChip.forceActiveFocus()
                                                    if (recentChip.modelData.unavailable === true) return
                                                    if (mouse.button === Qt.RightButton) {
                                                        panel.pinToggled(recentChip.modelData)
                                                        return
                                                    }
                                                    panel.activateItem(recentChip.modelData)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        GlassDivider { Layout.fillWidth: true }
                    }
                }

                delegate: LauncherResultItem {
                    id: resultRow
                    required property var modelData
                    required property int index
                    width: resultsList.width
                    item: resultRow.modelData
                    index: resultRow.index
                    query: panel.query
                    selected: resultRow.index === panel.selectedIndex
                    onHovered: if (panel.selectedIndex !== resultRow.index) panel.selectResult(resultRow.index)
                    onActivated: panel.activateItem(resultRow.modelData)
                    onPinToggled: panel.pinToggled(resultRow.modelData)
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                width: Math.min(parent.width - EmberTokens.spaceLg, 320)
                spacing: EmberTokens.spaceXs
                visible: panel.loading || panel.errorText !== "" || panel.showEmptyState

                Text {
                    Layout.fillWidth: true
                    visible: panel.loading
                    text: panel.searching ? "Searching…" : "Loading applications…"
                    horizontalAlignment: Text.AlignHCenter
                    color: EmberTokens.textSecondary
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeBody
                    font.weight: EmberTokens.weightMedium
                }

                Text {
                    Layout.fillWidth: true
                    visible: !panel.loading && panel.errorText !== ""
                    text: panel.errorText
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    color: EmberTokens.textDanger
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeBody
                }

                EmberCompactButton {
                    Layout.alignment: Qt.AlignHCenter
                    visible: !panel.loading && panel.errorText !== ""
                    text: "Retry"
                    accessibleName: "Retry loading launcher data"
                    focus: false
                    activeFocusOnTab: false
                    onClicked: panel.retryRequested()
                }

                Text {
                    Layout.fillWidth: true
                    visible: panel.showEmptyState
                    text: panel.searching
                        ? "No matches for \"" + panel.query.trim() + "\""
                        : "No items in " + panel.currentCategoryLabel
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    color: EmberTokens.textSecondary
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeBody
                    font.weight: EmberTokens.weightMedium
                }

                Text {
                    Layout.fillWidth: true
                    visible: panel.showEmptyState
                    text: panel.searching
                        ? "Try a shorter name, a keyword, or switch category with Tab."
                        : (panel.category === "files"
                            ? "No local files matched. The file search provider is available."
                            : "Applications appear here once the KDE menu model is ready.")
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    color: EmberTokens.textMuted
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeCaption
                }
            }
        }

        // Explicit confirmation bar for any future destructive action item.
        Rectangle {
            Layout.fillWidth: true
            visible: panel.pendingConfirmItem !== null
            implicitHeight: 42
            radius: EmberTokens.radiusSm
            color: EmberTokens.surfaceCard
            border.width: EmberTokens.borderWidth
            border.color: EmberTokens.statusWarn

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: EmberTokens.spaceSm
                anchors.rightMargin: EmberTokens.spaceXs
                spacing: EmberTokens.spaceXs

                Text {
                    Layout.fillWidth: true
                    text: panel.pendingConfirmItem
                        ? String(panel.pendingConfirmItem.confirmText
                            || ("Confirm " + (panel.pendingConfirmItem.title || "action") + "?"))
                        : ""
                    elide: Text.ElideRight
                    color: EmberTokens.textSecondary
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.textSm
                    font.weight: EmberTokens.weightMedium
                }

                EmberCompactButton {
                    text: "Cancel"
                    accessibleName: "Cancel action"
                    focus: false
                    activeFocusOnTab: false
                    onClicked: panel.cancelPending()
                }
                EmberCompactButton {
                    text: "Confirm"
                    accessibleName: "Confirm action"
                    active: true
                    focus: false
                    activeFocusOnTab: false
                    onClicked: panel.confirmPending()
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            visible: panel.noticeText !== ""
            implicitHeight: noticeLabel.implicitHeight + EmberTokens.spaceSm
            radius: EmberTokens.radiusSm
            color: EmberTokens.surfaceCard
            border.width: EmberTokens.borderWidth
            border.color: panel.noticeIsError ? EmberTokens.statusDanger : EmberTokens.borderSubtle

            Text {
                id: noticeLabel
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: EmberTokens.spaceSm
                anchors.rightMargin: EmberTokens.spaceSm
                anchors.verticalCenter: parent.verticalCenter
                text: panel.noticeText
                elide: Text.ElideRight
                color: panel.noticeIsError ? EmberTokens.textDanger : EmberTokens.textSecondary
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
            }
        }

        GlassDivider { Layout.fillWidth: true }

        Text {
            Layout.fillWidth: true
            text: panel.narrow
                ? "↑↓ Navigate · Enter Launch · Tab Category · Esc Close"
                : "↑↓ Navigate · Enter Launch · Tab Category · Ctrl+P Pin/Unpin · Esc Close"
            elide: Text.ElideRight
            maximumLineCount: 1
            horizontalAlignment: Text.AlignHCenter
            color: EmberTokens.textMuted
            font.family: EmberTokens.fontUi
            font.pixelSize: EmberTokens.textXs
        }
    }
}
