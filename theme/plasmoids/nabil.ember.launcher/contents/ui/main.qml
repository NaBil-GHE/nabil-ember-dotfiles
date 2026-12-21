import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.kicker as Kicker
import org.kde.kirigami as Kirigami
import "NabilEmber"

PlasmoidItem {
    id: root

    property string queryText: ""
    property int selectedIndex: 0
    readonly property bool searching: queryText.trim().length > 0

    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: compactRepresentation

    // Native KDE Kicker models: zero extra indexing daemon, zero timers
    Kicker.RecentUsageModel {
        id: recentModel
        ordering: 0
    }

    Kicker.RunnerModel {
        id: runnerModel
        runners: ["krunner_services", "krunner_shell", "calculator"]
        query: root.expanded ? root.queryText.trim() : ""
    }

    onExpandedChanged: {
        if (expanded) {
            root.queryText = ""
            root.selectedIndex = 0
            searchField.text = ""
            resultsList.currentIndex = 0
        }
    }

    function selectResult(index) {
        if (resultsList.count <= 0) return
        const clamped = Math.max(0, Math.min(resultsList.count - 1, index))
        resultsList.currentIndex = clamped
        root.selectedIndex = clamped
        resultsList.positionViewAtIndex(clamped, ListView.Contain)
    }

    function launchIndex(idx) {
        if (idx < 0) return
        if (root.searching) {
            if (runnerModel.count > 0) {
                const sub = runnerModel.modelForRow(0)
                if (sub && idx < sub.count) {
                    sub.trigger(idx, "", null)
                    root.expanded = false
                }
            }
        } else {
            if (idx < recentModel.count) {
                recentModel.trigger(idx, "", null)
                root.expanded = false
            }
        }
    }

    compactRepresentation: Item {
        Layout.minimumWidth: 38
        Layout.preferredWidth: 38
        Layout.fillHeight: true

        GlassPill {
            anchors.centerIn: parent
            width: 34
            height: Math.min(parent.height - 6, 32)
            hovered: compactMouse.containsMouse
            active: root.expanded

            Text {
                anchors.centerIn: parent
                text: "N"
                color: EmberTokens.crimson
                font.family: EmberTokens.fontUi
                font.pixelSize: 15
                font.bold: true
            }
        }

        MouseArea {
            id: compactMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
        }
    }

    fullRepresentation: GlassSurface {
        opacity: root.expanded ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: EmberTokens.lowResource ? 0 : 200 } }
        Layout.minimumWidth: 360
        Layout.minimumHeight: 400
        Layout.preferredWidth: 432
        Layout.preferredHeight: 490
        radius: EmberTokens.radiusLg

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: EmberTokens.spaceMd + 2
            spacing: EmberTokens.spaceSm + 2

            // Header
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "Applications"
                    color: EmberTokens.textPrimary
                    font.family: EmberTokens.fontUi
                    font.pixelSize: 19
                    font.bold: true
                    font.letterSpacing: -0.4
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: root.searching ? "KRunner" : "Recent Apps"
                    color: EmberTokens.textMuted
                    font.family: EmberTokens.fontMono
                    font.pixelSize: EmberTokens.textXs
                }
            }

            // Search Input
            QQC2.TextField {
                id: searchField
                Layout.fillWidth: true
                implicitHeight: 46
                leftPadding: 14
                rightPadding: 14
                text: ""
                color: EmberTokens.textPrimary
                placeholderTextColor: EmberTokens.textMuted
                placeholderText: "Search apps, commands, math..."
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.textMd + 1
                focus: true

                Component.onCompleted: forceActiveFocus()
                Connections {
                    target: root
                    function onExpandedChanged() {
                        if (root.expanded) searchField.forceActiveFocus()
                    }
                }

                background: Rectangle {
                    radius: EmberTokens.radiusMd
                    color: EmberTokens.surfaceCard
                    border.color: searchField.activeFocus ? EmberTokens.borderFocus : EmberTokens.borderRim
                    border.width: searchField.activeFocus ? 1.5 : 1
                }

                onTextChanged: {
                    if (root.queryText === text) return
                    root.queryText = text
                    root.selectedIndex = 0
                    resultsList.currentIndex = 0
                }

                Keys.onDownPressed: {
                    root.selectResult(resultsList.currentIndex + 1)
                }
                Keys.onUpPressed: {
                    root.selectResult(resultsList.currentIndex - 1)
                }
                Keys.onReturnPressed: root.launchIndex(resultsList.currentIndex)
                Keys.onEnterPressed: root.launchIndex(resultsList.currentIndex)
                Keys.onEscapePressed: {
                    if (text.length > 0) {
                        root.queryText = ""
                        text = ""
                        root.selectedIndex = 0
                        resultsList.currentIndex = 0
                    } else {
                        root.expanded = false
                    }
                }
            }

            GlassDivider { Layout.fillWidth: true }

            // Results / Recent Apps List
            ListView {
                id: resultsList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: EmberTokens.spaceXs
                currentIndex: 0
                onCountChanged: {
                    if (currentIndex >= count) currentIndex = Math.max(0, count - 1)
                    else if (currentIndex < 0 && count > 0) currentIndex = 0
                }
                model: root.searching
                    ? (runnerModel.count > 0 ? runnerModel.modelForRow(0) : null)
                    : recentModel

                delegate: Rectangle {
                    id: rowItem
                    required property int index
                    required property var model

                    width: resultsList.width
                    height: 46
                    radius: EmberTokens.radiusSm
                    color: ListView.isCurrentItem
                        ? EmberTokens.surfaceActive
                        : (rowMouse.containsMouse ? EmberTokens.surfaceHover : "transparent")
                    border.color: ListView.isCurrentItem ? EmberTokens.crimson : "transparent"
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        Kirigami.Icon {
                            Layout.preferredWidth: 22
                            Layout.preferredHeight: 22
                            source: rowItem.model.decoration || "application-x-executable"
                        }

                        Text {
                            Layout.fillWidth: true
                            text: rowItem.model.display || ""
                            elide: Text.ElideRight
                            color: EmberTokens.textPrimary
                            font.family: EmberTokens.fontUi
                            font.pixelSize: EmberTokens.textMd
                            font.bold: rowItem.ListView.isCurrentItem
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: {
                            resultsList.currentIndex = rowItem.index
                            root.selectedIndex = rowItem.index
                        }
                        onClicked: {
                            resultsList.currentIndex = rowItem.index
                            root.selectedIndex = rowItem.index
                            root.launchIndex(rowItem.index)
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: resultsList.count === 0
                    text: root.searching ? "No matches" : "No recent apps"
                    color: EmberTokens.textMuted
                    font.family: EmberTokens.fontUi
                    font.pixelSize: EmberTokens.textMd
                }
            }
        }
    }
}
