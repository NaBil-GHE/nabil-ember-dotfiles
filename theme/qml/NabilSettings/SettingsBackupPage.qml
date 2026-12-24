pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../NabilEmber"
import "settingsLogic.js" as Logic

ColumnLayout {
    id: page

    property bool cliAvailable: true
    property var snapshots: []
    property bool snapshotsLoading: false
    property bool snapshotsEmpty: false
    property string snapshotsError: ""
    property bool actionBusy: false
    property string busyKind: ""
    property string operationText: ""

    signal snapshotsReloadRequested()
    signal backupRequested(string name)
    signal restoreRequested(string snapshot, bool confirmed)

    spacing: EmberTokens.spaceLg

    property string selectedSnapshot: ""
    property string backupName: ""
    property string nameError: ""
    property string restoreError: ""
    property bool confirmOpen: false
    property bool confirmChecked: false

    readonly property int snapshotCount: snapshots ? snapshots.length : 0
    readonly property bool backupInProgress: actionBusy && busyKind === "backup"
    readonly property bool restoreInProgress: actionBusy && busyKind === "restore"

    function selectSnapshot(name) {
        if (actionBusy) return
        selectedSnapshot = name
        confirmOpen = false
        confirmChecked = false
        restoreError = ""
    }

    function submitBackup() {
        if (actionBusy) return
        const checked = Logic.validateBackupName(backupName)
        if (!checked.ok) {
            nameError = checked.error
            return
        }
        nameError = ""
        backupRequested(checked.name)
    }

    function requestRestore() {
        if (actionBusy) return
        if (selectedSnapshot === "" || snapshots.indexOf(selectedSnapshot) === -1) return
        restoreError = ""
        confirmChecked = false
        confirmOpen = true
    }

    function confirmRestore() {
        if (actionBusy || !confirmChecked) return
        const check = Logic.validateRestoreRequest(selectedSnapshot, snapshots, true, actionBusy)
        if (!check.ok) {
            restoreError = check.error
            return
        }
        const target = selectedSnapshot
        restoreError = ""
        confirmOpen = false
        confirmChecked = false
        restoreRequested(target, true)
    }

    onSnapshotsChanged: {
        if (selectedSnapshot !== "" && (!Array.isArray(snapshots) || snapshots.indexOf(selectedSnapshot) === -1)) {
            selectedSnapshot = ""
            confirmOpen = false
            confirmChecked = false
        }
    }

    SettingsPageHeader {
        Layout.fillWidth: true
        title: "Backup & Restore"
        description: "Create and restore local nabil-os snapshots of managed KDE, GTK, Plasma, Konsole, helper and wallpaper files. Restoration is destructive and always requires an explicit confirmation."
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: snapshotsColumn.implicitHeight + EmberTokens.cardPadding * 2
        objectName: "backupSnapshotsCard"

        ColumnLayout {
            id: snapshotsColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Saved snapshots"
                caption: page.snapshotsLoading
                    ? "Loading"
                    : (page.snapshotsError !== "" ? "Unavailable" : page.snapshotCount + (page.snapshotCount === 1 ? " snapshot" : " snapshots"))
                titleSize: EmberTokens.typeTitle
            }

            Text {
                Layout.fillWidth: true
                text: "Snapshots live under " + "${XDG_STATE_HOME:-~/.local/state}/nabil-ember/snapshots" + " unless NABIL_BACKUP_DIR is set. nabil-os list shows snapshot directories with a completion marker; restore re-checks the marker and home directory before changing anything."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            SettingsStatusBanner {
                Layout.fillWidth: true
                visible: page.restoreInProgress || page.backupInProgress
                kind: "info"
                title: page.restoreInProgress ? "Restoring snapshot" : "Creating backup"
                message: page.operationText !== "" ? page.operationText : "Waiting for nabil-os…"
            }

            SettingsStatusBanner {
                Layout.fillWidth: true
                visible: page.snapshotsError !== ""
                kind: "error"
                title: "Could not list snapshots"
                message: page.snapshotsError
                actionText: "Retry"
                onActionTriggered: page.snapshotsReloadRequested()
            }

            Text {
                Layout.fillWidth: true
                visible: page.snapshotsLoading && !page.snapshotsEmpty && page.snapshotCount === 0
                text: "Reading saved snapshots…"
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                textFormat: Text.PlainText
            }

            Text {
                Layout.fillWidth: true
                visible: !page.snapshotsLoading && page.snapshotsError === ""
                    && (page.snapshotsEmpty || page.snapshotCount === 0)
                text: "No snapshots found. Create a backup below to make the first snapshot."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: page.snapshotCount > 0
                spacing: EmberTokens.spaceXs

                Repeater {
                    model: page.snapshots
                    GlassButton {
                        required property string modelData
                        objectName: "backupSnapshot_" + modelData
                        Layout.fillWidth: true
                        compact: true
                        active: page.selectedSnapshot === modelData
                        text: modelData
                        accessibleName: "Select snapshot " + modelData
                            + (page.selectedSnapshot === modelData ? ", selected" : "")
                        enabled: !page.actionBusy
                        onClicked: page.selectSnapshot(modelData)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                GlassButton {
                    objectName: "backupRefreshButton"
                    text: "Refresh list"
                    accessibleName: "Refresh saved snapshot list"
                    compact: true
                    enabled: !page.actionBusy && !page.snapshotsLoading
                    onClicked: page.snapshotsReloadRequested()
                }

                Item { Layout.fillWidth: true }
            }
        }
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: restoreColumn.implicitHeight + EmberTokens.cardPadding * 2
        objectName: "backupRestoreCard"

        ColumnLayout {
            id: restoreColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Restore a snapshot"
                caption: page.selectedSnapshot !== "" ? page.selectedSnapshot : "Select a snapshot"
                titleSize: EmberTokens.typeTitle
            }

            Text {
                Layout.fillWidth: true
                text: "nabil-os restore first saves a before-restore snapshot, then overlays the selected snapshot's files into your home directory and restores state.env. Unrelated files are kept, but managed config files and wallpapers from the snapshot can be overwritten. Log out and back in afterward."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                Text {
                    Layout.fillWidth: true
                    text: page.selectedSnapshot !== ""
                        ? "Selected snapshot: " + page.selectedSnapshot
                        : "Select a snapshot from the list above to restore it."
                    color: page.selectedSnapshot !== "" ? EmberTokens.textSecondary : EmberTokens.textMuted
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.typeCaption
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                }

                GlassButton {
                    objectName: "backupReviewRestoreButton"
                    text: "Review restore…"
                    accessibleName: "Review restore for selected snapshot"
                    compact: true
                    enabled: !page.actionBusy && page.selectedSnapshot !== "" && page.snapshots.indexOf(page.selectedSnapshot) !== -1
                    onClicked: page.requestRestore()
                }
            }

            Text {
                Layout.fillWidth: true
                visible: page.restoreError !== ""
                text: page.restoreError
                color: EmberTokens.statusDanger
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }

            SettingsStatusBanner {
                Layout.fillWidth: true
                visible: page.confirmOpen
                kind: "warning"
                title: "Overwrite current managed files from " + page.selectedSnapshot + "?"
                message: "This is destructive for managed files contained in the snapshot. A safety snapshot is created first, but you must still confirm explicitly."
                dismissible: true
                onDismissRequested: {
                    page.confirmOpen = false
                    page.confirmChecked = false
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: page.confirmOpen
                spacing: EmberTokens.spaceSm

                GlassToggle {
                    objectName: "backupRestoreConfirmToggle"
                    text: "I understand this overwrites current managed files"
                    checked: page.confirmChecked
                    enabled: !page.actionBusy
                    onToggled: (value) => page.confirmChecked = value
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: EmberTokens.spaceSm

                    GlassButton {
                        objectName: "backupRestoreConfirmButton"
                        text: page.restoreInProgress ? "Restoring…" : "Restore snapshot now"
                        accessibleName: "Confirm destructive restore of snapshot " + page.selectedSnapshot
                        compact: true
                        active: page.confirmChecked
                        enabled: !page.actionBusy && page.confirmChecked && page.selectedSnapshot !== ""
                        onClicked: page.confirmRestore()
                    }

                    GlassButton {
                        text: "Cancel"
                        accessibleName: "Cancel snapshot restore"
                        compact: true
                        enabled: !page.actionBusy
                        onClicked: {
                            page.confirmOpen = false
                            page.confirmChecked = false
                        }
                    }

                    Item { Layout.fillWidth: true }
                }
            }
        }
    }

    GlassCard {
        Layout.fillWidth: true
        Layout.preferredHeight: createColumn.implicitHeight + EmberTokens.cardPadding * 2
        objectName: "backupCreateCard"

        ColumnLayout {
            id: createColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: EmberTokens.cardPadding
            spacing: EmberTokens.spaceSm

            GlassSectionHeader {
                Layout.fillWidth: true
                text: "Create a backup"
                caption: "nabil-os backup"
                titleSize: EmberTokens.typeTitle
            }

            Text {
                Layout.fillWidth: true
                text: "Saves selected KDE/GTK configs, autostart entries, icons, Plasma assets, Konsole profiles, helper scripts, wallpapers and state.env. Leave the name empty to let nabil-os create a timestamped snapshot name. VS Code and system settings are outside these snapshots."
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: EmberTokens.spaceSm

                SettingsTextInput {
                    objectName: "backupNameInput"
                    Layout.fillWidth: true
                    placeholder: "Optional snapshot name"
                    accessibleName: "Optional backup snapshot name"
                    maximumLength: 120
                    invalid: page.nameError !== ""
                    text: page.backupName
                    onTextChanged: {
                        page.backupName = text
                        if (page.nameError !== "") page.nameError = ""
                    }
                    onAccepted: page.submitBackup()
                }

                GlassButton {
                    objectName: "backupCreateButton"
                    text: page.backupInProgress ? "Creating backup…" : "Create backup"
                    accessibleName: "Create a new local snapshot backup"
                    compact: true
                    active: true
                    enabled: page.cliAvailable && !page.actionBusy
                    onClicked: page.submitBackup()
                }
            }

            Text {
                Layout.fillWidth: true
                visible: page.nameError !== ""
                text: page.nameError
                color: EmberTokens.statusDanger
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }

            Text {
                Layout.fillWidth: true
                visible: !page.cliAvailable
                text: "nabil-os CLI is unavailable, so backups and restores are disabled."
                color: EmberTokens.statusWarn
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }
        }
    }
}
