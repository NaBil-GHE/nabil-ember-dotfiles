pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../NabilEmber"
import "../NabilLauncher/launcherSearch.js" as Search
import "settingsLogic.js" as Logic

ColumnLayout {
    id: page

    property bool launcherLoaded: false
    property bool launcherLoading: false
    property string launcherError: ""
    property bool historyEnabled: true
    property var pinned: []
    property var history: []
    property var apps: []
    property bool appsLoading: false
    property bool appsLoaded: false
    property string appsError: ""
    property var providers: []
    property bool providersLoading: false
    property string providersError: ""
    property bool launcherBusy: false
    property string operationText: ""

    signal reloadRequested()
    signal historyEnabledRequested(bool enabled)
    signal clearHistoryRequested()
    signal pinRequested(string id, bool pinned)

    spacing: EmberTokens.spaceLg

    property string appFilter: ""
    property bool clearConfirmOpen: false
    readonly property var filteredApps: Logic.filterLauncherApps(apps, appFilter)
    readonly property int pinnedCount: pinned ? pinned.length : 0
    readonly property int historyCount: history ? history.length : 0

    function appTitle(id) {
        if (!Array.isArray(apps)) return ""
        for (var i = 0; i < apps.length; ++i) {
            if (apps[i] && apps[i].id === id) return apps[i].title
        }
        return ""
    }

    function itemTitle(id) {
        var action = Logic.launcherActionTitle(id)
        if (action !== "") return action
        if (id.indexOf("app:") === 0) {
            var title = appTitle(id)
            if (title !== "") return title
            return Search.fallbackTitleFromId(id) + " (not installed)"
        }
        return id
    }

    function isPinned(id) {
        return Array.isArray(pinned) && pinned.indexOf(id) !== -1
    }

    function canPin(id) {
        return isPinned(id) || pinnedCount < Search.MAX_PINNED
    }

    function historyEntryTitle(id) {
        var title = appTitle(id)
        return title !== "" ? title : Search.fallbackTitleFromId(id)
    }

    onPinnedChanged: {
        // Keep the local confirmation closed once the write completes.
        if (!launcherBusy) clearConfirmOpen = false
    }

    SettingsPageHeader {
        Layout.fillWidth: true
        title: "Launcher"
        description: "Manage the local preferences shared with Ember Smart Launcher. Settings reads and writes the same bounded state format in ~/.config/nabil-ember-launcherrc through shared lock-aware commands and re-reads the config after every change."
    }

    SettingsStatusBanner {
        Layout.fillWidth: true
        visible: page.launcherError !== ""
        kind: "error"
        title: "Launcher configuration unavailable"
        message: page.launcherError
        actionText: "Retry"
        onActionTriggered: page.reloadRequested()
    }

    SettingsStatusBanner {
        Layout.fillWidth: true
        visible: page.launcherLoading && !page.launcherLoaded
        kind: "info"
        title: "Loading launcher preferences"
        message: "Reading ~/.config/nabil-ember-launcherrc…"
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: historyColumn.implicitHeight + EmberTokens.cardPadding * 2
        objectName: "launcherHistoryCard"

        ColumnLayout {
            id: historyColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Launch history"
                caption: page.launcherLoaded ? page.historyCount + " entries" : "Loading"
                titleSize: EmberTokens.typeTitle
            }

            Text {
                Layout.fillWidth: true
                text: "When enabled, Ember Launcher records only app launches made from its own results, bounded to the newest " + Search.MAX_HISTORY + " apps. Actions, files and settings are never recorded. Turning history off keeps existing entries until you clear them."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                GlassStatusIndicator {
                    status: page.historyEnabled ? "ok" : "neutral"
                    text: page.historyEnabled ? "History on" : "History off"
                    accessibleName: "Launch history " + (page.historyEnabled ? "enabled" : "disabled")
                }

                Item { Layout.fillWidth: true }

                GlassToggle {
                    objectName: "launcherHistoryToggle"
                    text: "Enable launch history"
                    checked: page.historyEnabled
                    enabled: page.launcherLoaded && !page.launcherBusy
                    onToggled: (value) => page.historyEnabledRequested(value)
                }
            }

            SettingsStatusBanner {
                Layout.fillWidth: true
                visible: page.clearConfirmOpen
                kind: "warning"
                title: "Clear all launch history?"
                message: "This removes the local history list from nabil-ember-launcherrc. Pinned apps and actions are kept."
                actionText: "Confirm clear"
                dismissible: true
                onActionTriggered: {
                    page.clearConfirmOpen = false
                    page.clearHistoryRequested()
                }
                onDismissRequested: page.clearConfirmOpen = false
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                GlassButton {
                    objectName: "launcherClearHistoryButton"
                    text: "Clear history"
                    accessibleName: "Clear launcher launch history"
                    compact: true
                    enabled: page.launcherLoaded && !page.launcherBusy && page.historyCount > 0
                    onClicked: page.clearConfirmOpen = true
                }

                GlassButton {
                    objectName: "launcherReloadButton"
                    text: "Refresh launcher data"
                    accessibleName: "Refresh launcher preferences, apps and providers"
                    compact: true
                    enabled: !page.launcherBusy && !page.appsLoading
                    onClicked: page.reloadRequested()
                }

                Text {
                    Layout.fillWidth: true
                    visible: page.launcherBusy && page.operationText !== ""
                    text: page.operationText
                    color: EmberTokens.statusInfo
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeCaption
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: page.historyCount > 0
                spacing: 2

                Repeater {
                    model: page.history ? page.history.slice(0, 5) : []
                    RowLayout {
                        id: historyRow
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: EmberTokens.spaceSm

                        Text {
                            Layout.fillWidth: true
                            text: page.historyEntryTitle(historyRow.modelData.id)
                            color: EmberTokens.textSecondary
                            font.family: EmberTokens.fontUi
                            font.pixelSize: EmberTokens.typeCaption
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }

                        Text {
                            text: historyRow.modelData.count + "×"
                            color: EmberTokens.textMuted
                            font.family: EmberTokens.fontMono
                            font.pixelSize: EmberTokens.typeCaption
                            textFormat: Text.PlainText
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: page.historyCount > 5
                    text: "Showing the 5 most recent of " + page.historyCount + " entries."
                    color: EmberTokens.textMuted
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeCaption
                    textFormat: Text.PlainText
                }
            }

            Text {
                Layout.fillWidth: true
                visible: page.launcherLoaded && page.historyCount === 0
                text: "No recorded app launches."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                textFormat: Text.PlainText
            }
        }
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: pinnedColumn.implicitHeight + EmberTokens.cardPadding * 2
        objectName: "launcherPinnedCard"

        ColumnLayout {
            id: pinnedColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Pinned items"
                caption: page.pinnedCount + " / " + Search.MAX_PINNED
                titleSize: EmberTokens.typeTitle
            }

            Text {
                Layout.fillWidth: true
                text: "Pinned apps and quick actions appear together at the top of Ember Launcher. Unavailable apps stay listed so you can unpin them safely."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            Text {
                Layout.fillWidth: true
                visible: page.pinnedCount === 0
                text: "Nothing is pinned yet."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                textFormat: Text.PlainText
            }

            Flow {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceXs

                Repeater {
                    model: page.pinned ? page.pinned : []
                    GlassButton {
                        required property string modelData
                        objectName: "launcherUnpin_" + modelData
                        compact: true
                        active: true
                        text: "Unpin  " + page.itemTitle(modelData)
                        accessibleName: "Unpin " + page.itemTitle(modelData)
                        enabled: page.launcherLoaded && !page.launcherBusy
                        onClicked: page.pinRequested(modelData, false)
                    }
                }
            }
        }
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: actionsColumn.implicitHeight + EmberTokens.cardPadding * 2
        objectName: "launcherActionsCard"

        ColumnLayout {
            id: actionsColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Quick actions"
                caption: "Allowlisted"
                titleSize: EmberTokens.typeTitle
            }

            Text {
                Layout.fillWidth: true
                text: "These fixed Ember actions can be pinned to the launcher. Their commands and availability checks stay in the Launcher controller; Settings only stores the selected IDs in the shared launcher state."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            Repeater {
                model: Logic.LAUNCHER_ACTIONS
                RowLayout {
                    id: actionRow
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: EmberTokens.spaceSm

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            Layout.fillWidth: true
                            text: actionRow.modelData.title
                            color: EmberTokens.textSecondary
                            font.family: EmberTokens.fontUi
                            font.pixelSize: EmberTokens.typeBody
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }
                        Text {
                            Layout.fillWidth: true
                            text: actionRow.modelData.description
                            color: EmberTokens.textMuted
                            font.family: EmberTokens.fontUi
                            font.pixelSize: EmberTokens.typeCaption
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }
                    }

                    GlassButton {
                        objectName: "launcherActionPin_" + actionRow.modelData.id
                        compact: true
                        active: page.isPinned(actionRow.modelData.id)
                        text: page.isPinned(actionRow.modelData.id) ? "Unpin" : "Pin"
                        accessibleName: (page.isPinned(actionRow.modelData.id) ? "Unpin action " : "Pin action ") + actionRow.modelData.title
                        enabled: page.launcherLoaded && !page.launcherBusy && page.canPin(actionRow.modelData.id)
                        onClicked: page.pinRequested(actionRow.modelData.id, !page.isPinned(actionRow.modelData.id))
                    }
                }
            }
        }
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: appsColumn.implicitHeight + EmberTokens.cardPadding * 2
        objectName: "launcherAppsCard"

        ColumnLayout {
            id: appsColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Installed applications"
                caption: page.appsLoading
                    ? "Loading"
                    : (page.appsLoaded ? page.apps.length + " apps" : "Unavailable")
                titleSize: EmberTokens.typeTitle
            }

            Text {
                Layout.fillWidth: true
                text: "App IDs use the same app:<name>.desktop format as Ember Launcher, read from the local XDG application desktop files. No network access or external indexer is used."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            SettingsStatusBanner {
                Layout.fillWidth: true
                visible: page.appsError !== ""
                kind: "error"
                title: "Installed applications unavailable"
                message: page.appsError
                actionText: "Retry"
                onActionTriggered: page.reloadRequested()
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                SettingsTextInput {
                    id: appSearch
                    objectName: "launcherAppSearch"
                    Layout.fillWidth: true
                    placeholder: "Filter installed applications…"
                    accessibleName: "Filter installed applications"
                    text: page.appFilter
                    onTextChanged: page.appFilter = text
                }

                Text {
                    visible: page.appsLoaded
                    text: page.filteredApps.length + (page.filteredApps.length === 1 ? " match" : " matches")
                    color: EmberTokens.textMuted
                    font.family: EmberTokens.fontMono
                    font.pixelSize: EmberTokens.typeCaption
                    textFormat: Text.PlainText
                }
            }

            Text {
                Layout.fillWidth: true
                visible: page.appsLoading && !page.appsLoaded
                text: "Loading installed applications…"
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                textFormat: Text.PlainText
            }

            Text {
                Layout.fillWidth: true
                visible: page.appsLoaded && page.appsError === "" && page.filteredApps.length === 0
                text: page.apps.length === 0
                    ? "No application entries were found in the local desktop directories."
                    : "No applications match this filter."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            ListView {
                id: appList
                Layout.fillWidth: true
                Layout.preferredHeight: page.filteredApps.length === 0 ? 0 : Math.min(320, contentHeight)
                visible: page.filteredApps.length > 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: 2
                model: page.filteredApps

                delegate: RowLayout {
                    id: appRow
                    required property var modelData
                    width: appList.width
                    height: 38
                    spacing: EmberTokens.spaceSm

                    Text {
                        Layout.fillWidth: true
                        text: appRow.modelData.title
                        color: EmberTokens.textSecondary
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeBody
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }

                    Text {
                        text: appRow.modelData.id
                        color: EmberTokens.textMuted
                        font.family: EmberTokens.fontMono
                        font.pixelSize: EmberTokens.typeCaption
                        elide: Text.ElideMiddle
                        Layout.maximumWidth: appList.width * 0.38
                        textFormat: Text.PlainText
                    }

                    GlassButton {
                        objectName: "launcherAppPin_" + appRow.modelData.id
                        compact: true
                        active: page.isPinned(appRow.modelData.id)
                        text: page.isPinned(appRow.modelData.id) ? "Unpin" : "Pin"
                        accessibleName: (page.isPinned(appRow.modelData.id) ? "Unpin " : "Pin ") + appRow.modelData.title
                        enabled: page.launcherLoaded && !page.launcherBusy && page.canPin(appRow.modelData.id)
                        onClicked: page.pinRequested(appRow.modelData.id, !page.isPinned(appRow.modelData.id))
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                visible: page.pinnedCount >= Search.MAX_PINNED
                text: "Pinned limit reached (" + Search.MAX_PINNED + "). Unpin an item before adding another."
                color: EmberTokens.statusWarn
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }
        }
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: providersColumn.implicitHeight + EmberTokens.cardPadding * 2
        objectName: "launcherProvidersCard"

        ColumnLayout {
            id: providersColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Available search providers"
                caption: page.providersLoading ? "Checking" : "Read-only probe"
                titleSize: EmberTokens.typeTitle
            }

            SettingsStatusBanner {
                Layout.fillWidth: true
                visible: page.providersError !== ""
                kind: "error"
                title: "Provider status unavailable"
                message: page.providersError
                actionText: "Retry"
                onActionTriggered: page.reloadRequested()
            }

            Repeater {
                model: page.providers
                RowLayout {
                    id: providerRow
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: EmberTokens.spaceSm

                    GlassStatusIndicator {
                        status: providerRow.modelData.available ? "ok" : "neutral"
                        text: providerRow.modelData.label
                        accessibleName: providerRow.modelData.label + " "
                            + (providerRow.modelData.available ? "available" : "unavailable")
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        Layout.maximumWidth: providersColumn.width * 0.45
                        text: providerRow.modelData.available ? "Available" : "Unavailable"
                        color: providerRow.modelData.available ? EmberTokens.statusOk : EmberTokens.textMuted
                        font.family: EmberTokens.fontMono
                        font.pixelSize: EmberTokens.typeCaption
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                visible: page.providersLoading && page.providers.length === 0
                text: "Checking local KRunner and Baloo availability…"
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                textFormat: Text.PlainText
            }
        }
    }
}
