pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../NabilEmber"

ColumnLayout {
    id: page

    property bool stateLoaded: false
    property bool stateLoading: false
    property bool cliAvailable: true
    property bool accentAvailable: true
    property bool actionBusy: false
    property string operationText: ""
    property string activeTheme: ""
    property string pendingTheme: ""
    property string failedTheme: ""
    property string activePerformance: ""
    property string wallpaperUrl: ""
    property string wallpaperName: ""
    property var wallpapers: []
    property bool wallpapersLoading: false
    property bool wallpapersEmpty: false
    property string wallpapersError: ""
    property bool automaticAccent: false

    signal themePreviewRequested(string id)
    signal appearanceApplyRequested()
    signal appearanceCancelRequested()
    signal wallpaperNextRequested()
    signal wallpaperReloadRequested()
    signal wallpaperSelected(int index)
    signal accentToggleRequested(bool enabled)
    signal accentResetRequested()
    signal appearanceResetRequested()

    spacing: EmberTokens.spaceLg

    readonly property var themeOptions: [
        { id: "ember", label: "Ember" },
        { id: "nordic", label: "Nordic" },
        { id: "minimal", label: "Minimal" },
        { id: "ice", label: "Obsidian Ice" }
    ]

    property bool resetConfirmOpen: false

    function themeLabel(id) {
        switch (id) {
        case "ember": return "Ember"
        case "nordic": return "Nordic"
        case "minimal": return "Minimal"
        case "ice": return "Obsidian Ice"
        default: return id || "Unavailable"
        }
    }

    SettingsPageHeader {
        Layout.fillWidth: true
        title: "Appearance"
        description: "Choose an Ember theme, preview it from the shared palette tokens, apply wallpapers and control the wallpaper accent. Confirmed values come from nabil-os ui-state."
    }

    GlassCard {
        Layout.fillWidth: true
        visible: page.stateLoading && !page.stateLoaded
        Layout.preferredHeight: loadingColumn.implicitHeight + EmberTokens.cardPadding * 2

        ColumnLayout {
            id: loadingColumn
            anchors.fill: parent
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm
            GlassStatusIndicator {
                status: "info"
                text: "Loading confirmed appearance…"
            }
        }
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: themeColumn.implicitHeight + EmberTokens.cardPadding * 2
        objectName: "appearanceThemeCard"

        ColumnLayout {
            id: themeColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceMd

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Theme"
                caption: page.stateLoaded
                    ? "Active: " + page.themeLabel(page.activeTheme)
                    : (page.stateLoading ? "Loading" : "Unavailable")
                titleSize: EmberTokens.typeTitle
            }

            Text {
                Layout.fillWidth: true
                text: "Theme cards use the real EmberTokens palette values. Select a card, then Apply to switch the desktop theme and GTK styling through nabil-os theme."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            GridLayout {
                Layout.fillWidth: true
                columns: page.width < 470 ? 1 : (page.width < 760 ? 2 : 4)
                columnSpacing: EmberTokens.spaceMd
                rowSpacing: EmberTokens.spaceMd

                Repeater {
                    model: page.themeOptions
                    SettingsThemeCard {
                        required property var modelData
                        objectName: "themeCard_" + modelData.id
                        Layout.fillWidth: true
                        themeId: modelData.id
                        label: modelData.label
                        paletteMap: EmberTokens.themePalette(modelData.id)
                        selected: page.activeTheme === modelData.id
                        pending: page.pendingTheme === modelData.id
                        failed: page.failedTheme === modelData.id
                        enabled: page.stateLoaded && page.cliAvailable && !page.actionBusy
                        onClicked: page.themePreviewRequested(modelData.id)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                Text {
                    Layout.fillWidth: true
                    text: page.pendingTheme !== ""
                        ? "Pending: " + page.themeLabel(page.pendingTheme) + ". Apply to confirm the change."
                        : (page.failedTheme !== ""
                            ? "Could not apply " + page.themeLabel(page.failedTheme) + ". Active theme remains " + page.themeLabel(page.activeTheme) + "."
                            : "No unapplied theme changes.")
                    color: page.failedTheme !== ""
                        ? EmberTokens.statusDanger
                        : (page.pendingTheme !== "" ? EmberTokens.statusWarn : EmberTokens.textMuted)
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeCaption
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                }

                GlassButton {
                    objectName: "appearanceCancelButton"
                    text: "Cancel"
                    accessibleName: "Cancel pending theme change"
                    compact: true
                    enabled: page.stateLoaded && !page.actionBusy && (page.pendingTheme !== "" || page.failedTheme !== "")
                    onClicked: page.appearanceCancelRequested()
                }

                GlassButton {
                    objectName: "appearanceApplyButton"
                    text: "Apply theme"
                    accessibleName: "Apply selected theme"
                    active: page.pendingTheme !== ""
                    enabled: page.stateLoaded && page.cliAvailable && !page.actionBusy && page.pendingTheme !== ""
                    onClicked: page.appearanceApplyRequested()
                }
            }

            Text {
                Layout.fillWidth: true
                visible: page.actionBusy && page.operationText !== ""
                text: page.operationText
                color: EmberTokens.statusInfo
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                textFormat: Text.PlainText
            }
        }
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: wallpaperColumn.implicitHeight + EmberTokens.cardPadding * 2
        objectName: "appearanceWallpaperCard"

        ColumnLayout {
            id: wallpaperColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceMd

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Wallpaper"
                caption: page.wallpaperName !== "" ? page.wallpaperName : "Not set"
                titleSize: EmberTokens.typeTitle
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 176
                radius: EmberTokens.radiusMd
                color: EmberTokens.backgroundInset
                border.color: EmberTokens.borderRim
                border.width: EmberTokens.borderWidth
                clip: true

                Image {
                    id: wallpaperPreview
                    anchors.fill: parent
                    visible: page.wallpaperUrl !== ""
                    source: page.wallpaperUrl
                    sourceSize.width: 960
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    Accessible.name: page.wallpaperName !== ""
                        ? "Current wallpaper " + page.wallpaperName
                        : "No current wallpaper"
                }

                Rectangle {
                    anchors.fill: parent
                    visible: page.wallpaperUrl !== ""
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "#D90D0D11" }
                        GradientStop { position: 0.72; color: "#330D0D11" }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: page.wallpaperUrl === ""
                    text: page.stateLoaded ? "No wallpaper selected" : "Loading wallpaper…"
                    color: EmberTokens.textMuted
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeBody
                    textFormat: Text.PlainText
                }

                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: EmberTokens.spaceLg
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    visible: page.wallpaperUrl !== ""

                    Text {
                        id: clock
                        color: EmberTokens.textPrimary
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.text2xl + 8
                        font.weight: EmberTokens.weightLight
                        text: Qt.formatTime(new Date(), "hh:mm")
                        textFormat: Text.PlainText
                        Timer {
                            interval: Math.max(1000, (60 - new Date().getSeconds()) * 1000 + 40)
                            running: page.visible && (page.Window.window ? page.Window.window.visible : true)
                            repeat: true
                            onTriggered: {
                                clock.text = Qt.formatTime(new Date(), "hh:mm")
                                interval = Math.max(1000, (60 - new Date().getSeconds()) * 1000 + 40)
                            }
                        }
                    }
                    Text {
                        color: EmberTokens.textSecondary
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeBody
                        text: Qt.formatDate(new Date(), "dddd, d MMMM")
                        textFormat: Text.PlainText
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                Text {
                    Layout.fillWidth: true
                    text: page.wallpapersLoading
                        ? "Loading wallpapers…"
                        : (page.wallpapers.length + " wallpaper" + (page.wallpapers.length === 1 ? "" : "s") + " in ~/Pictures/Wallpapers")
                    color: EmberTokens.textMuted
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeCaption
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                }

                GlassButton {
                    objectName: "wallpaperReloadButton"
                    text: "Refresh list"
                    accessibleName: "Refresh wallpaper list"
                    compact: true
                    enabled: !page.actionBusy
                    onClicked: page.wallpaperReloadRequested()
                }

                GlassButton {
                    objectName: "wallpaperNextButton"
                    text: "Next wallpaper"
                    accessibleName: "Switch to next wallpaper"
                    compact: true
                    enabled: page.stateLoaded && page.cliAvailable && !page.actionBusy
                        && !page.wallpapersLoading && page.wallpapers.length > 0
                    onClicked: page.wallpaperNextRequested()
                }
            }

            SettingsStatusBanner {
                Layout.fillWidth: true
                visible: page.wallpapersError !== ""
                kind: "error"
                title: "Could not load wallpapers"
                message: page.wallpapersError
                actionText: "Retry"
                onActionTriggered: page.wallpaperReloadRequested()
            }

            Text {
                Layout.fillWidth: true
                visible: !page.wallpapersLoading && page.wallpapersError === ""
                    && (page.wallpapersEmpty || page.wallpapers.length === 0)
                text: "No wallpapers found in ~/Pictures/Wallpapers. Add PNG, JPEG or WebP images there, then refresh. Personal wallpaper files are never overwritten by Settings."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            Flow {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                Repeater {
                    model: page.wallpapers
                    GlassButton {
                        required property var modelData
                        objectName: "wallpaperItem_" + modelData.index
                        width: Math.min(implicitWidth, Math.max(140, page.width - 32))
                        compact: true
                        active: modelData.active
                        text: (modelData.active ? "★ " : "") + modelData.name
                        accessibleName: "Apply wallpaper " + modelData.name + (modelData.active ? ", active" : "")
                        enabled: page.stateLoaded && page.cliAvailable && !page.actionBusy && !modelData.active
                        onClicked: page.wallpaperSelected(modelData.index)
                    }
                }
            }

            GlassDivider { Layout.fillWidth: true }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceMd

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    GlassToggle {
                        objectName: "accentAutoToggle"
                        text: "Match accent to wallpaper"
                        checked: page.automaticAccent
                        enabled: page.stateLoaded && page.cliAvailable && page.accentAvailable && !page.actionBusy
                        onToggled: (value) => page.accentToggleRequested(value)
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: page.accentAvailable
                        text: "Applies immediately through nabil-os accent auto/off and is confirmed from ui-state. Your wallpaper files are never modified."
                        color: EmberTokens.textMuted
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeCaption
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: !page.accentAvailable
                        text: "Wallpaper accent controls need python3 and the installed accent.py helper."
                        color: EmberTokens.statusWarn
                        font.family: EmberTokens.fontUi
                        font.pixelSize: EmberTokens.typeCaption
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                    }
                }

                GlassButton {
                    objectName: "accentResetButton"
                    text: "Reset override"
                    accessibleName: "Reset saved wallpaper accent override and resample"
                    compact: true
                    enabled: page.stateLoaded && page.cliAvailable && page.accentAvailable && !page.actionBusy && page.wallpaperUrl !== ""
                    onClicked: page.accentResetRequested()
                }
            }
        }
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: resetColumn.implicitHeight + EmberTokens.cardPadding * 2
        objectName: "appearanceResetCard"

        ColumnLayout {
            id: resetColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Safe preference reset"
                caption: "Wallpapers untouched"
                titleSize: EmberTokens.typeTitle
            }

            Text {
                Layout.fillWidth: true
                text: "Restores the Ember theme and returns the accent to the theme default. It does not delete, move or overwrite wallpapers, backups or personal files."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            Text {
                Layout.fillWidth: true
                visible: !page.accentAvailable
                text: "Restoring appearance defaults needs python3, plasma-apply-colorscheme and the installed accent.py helper so the accent can also be reset. It is disabled while those are unavailable."
                color: EmberTokens.statusWarn
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                GlassButton {
                    objectName: "appearanceResetButton"
                    text: "Restore appearance defaults"
                    accessibleName: "Restore default appearance preferences"
                    enabled: page.stateLoaded && page.cliAvailable && page.accentAvailable && !page.actionBusy
                        && !(page.activeTheme === "ember" && !page.automaticAccent)
                    onClicked: page.resetConfirmOpen = true
                }

                Item { Layout.fillWidth: true }
            }

            SettingsStatusBanner {
                Layout.fillWidth: true
                visible: page.resetConfirmOpen
                kind: "warning"
                title: "Apply Ember theme and theme-default accent?"
                message: "This only changes appearance preferences. Cancel to keep the current theme and accent."
                actionText: "Confirm reset"
                dismissible: true
                onActionTriggered: {
                    page.resetConfirmOpen = false
                    page.appearanceResetRequested()
                }
                onDismissRequested: page.resetConfirmOpen = false
            }
        }
    }
}
