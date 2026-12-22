pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../NabilEmber"
import "launcherSearch.js" as Search

// One ranked result row. Presentation only: activation and pinning are emitted
// to the owning panel/controller.
Rectangle {
    id: rowItem

    property var item: ({})
    property int index: 0
    property bool selected: false
    property string query: ""
    property bool showPinButton: true
    property int shortcutMode: 0

    readonly property string title: String(item.title || item.name || "")
    readonly property string subtitle: String(item.description !== undefined && item.description !== ""
        ? item.description
        : (item.subtitle || ""))
    readonly property string badge: String(item.badge || categoryLabel(item.category || "apps"))
    readonly property string shortcut: String(item.shortcut || "")
    readonly property bool pinned: item.pinned === true
    readonly property bool unavailable: item.unavailable === true
    readonly property bool confirmRequired: item.confirm === true
    readonly property bool pinnable: item.pinnable !== false
        && (item.category === "apps" || item.category === "actions"
            || item.category === undefined)

    signal activated()
    signal pinToggled()
    signal hovered()

    function categoryLabel(category) {
        switch (category) {
        case "apps": return "App"
        case "actions": return "Action"
        case "files": return "File"
        case "settings": return "Settings"
        default: return ""
        }
    }

    implicitHeight: 58
    radius: EmberTokens.radiusSm
    color: selected
        ? EmberTokens.surfaceActive
        : (rowMouse.containsMouse ? EmberTokens.surfaceHover : "transparent")
    border.width: selected ? EmberTokens.borderWidth : 0
    border.color: selected ? EmberTokens.borderActive : "transparent"
    opacity: unavailable ? 0.55 : 1

    Accessible.role: Accessible.ListItem
    Accessible.name: title + (subtitle !== "" ? ", " + subtitle : "") + ", " + badge
    Accessible.description: shortcut !== "" ? shortcut : ""
    Accessible.selected: selected
    Accessible.onPressAction: if (!unavailable) rowItem.activated()

    Behavior on color {
        enabled: EmberTokens.animFast > 0 && rowItem.visible
        ColorAnimation { duration: EmberTokens.animFast }
    }

    // Restrained selection indicator on the leading edge.
    Rectangle {
        anchors.left: parent.left
        anchors.leftMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        width: 3
        height: parent.height - 18
        radius: 2
        color: EmberTokens.accent
        opacity: rowItem.selected ? 1 : 0
        visible: rowItem.selected
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: EmberTokens.spaceSm + 2
        anchors.rightMargin: EmberTokens.spaceSm
        spacing: EmberTokens.spaceSm + 2

        Rectangle {
            Layout.preferredWidth: 34
            Layout.preferredHeight: 34
            Layout.alignment: Qt.AlignVCenter
            radius: EmberTokens.radiusSm
            color: EmberTokens.surfaceLevel2
            border.width: EmberTokens.borderWidth
            border.color: EmberTokens.borderSubtle

            Kirigami.Icon {
                anchors.centerIn: parent
                width: 22
                height: 22
                source: rowItem.item.icon || "application-x-executable"
                fallback: "application-x-executable"
                animated: false
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 1

            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: Search.highlightMarkup(rowItem.title, rowItem.query, EmberTokens.accent)
                textFormat: Text.RichText
                wrapMode: Text.NoWrap
                elide: Text.ElideRight
                maximumLineCount: 1
                color: EmberTokens.textPrimary
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeBody + 1
                font.weight: rowItem.selected ? EmberTokens.weightDemiBold : EmberTokens.weightMedium
            }

            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                visible: text !== ""
                text: rowItem.subtitle !== ""
                    ? Search.highlightMarkup(rowItem.subtitle, rowItem.query, EmberTokens.orangeGlow)
                    : ""
                textFormat: Text.RichText
                wrapMode: Text.NoWrap
                elide: Text.ElideRight
                maximumLineCount: 1
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.typeCaption
            }
        }

        // Category badge is hidden on very narrow popups so titles keep room.
        GlassPill {
            Layout.preferredHeight: 22
            Layout.preferredWidth: badgeText.implicitWidth + EmberTokens.spaceMd
            visible: rowItem.width >= 330 && rowItem.badge !== ""
            active: rowItem.selected
            level: 2

            Text {
                id: badgeText
                anchors.centerIn: parent
                text: rowItem.badge
                color: EmberTokens.textMuted
                font.family: EmberTokens.fontUi
                font.pixelSize: EmberTokens.textXs
                font.weight: EmberTokens.weightDemiBold
            }
        }

        EmberCompactButton {
            visible: rowItem.shortcut !== ""
            text: rowItem.shortcut
            accessibleName: "Shortcut " + rowItem.shortcut
            textColor: EmberTokens.textMuted
            enabled: false
            focus: false
            activeFocusOnTab: false
            minWidth: 0
            horizontalPadding: 2
        }

        EmberCompactButton {
            id: pinButton
            visible: rowItem.showPinButton && rowItem.pinnable
                && (rowItem.selected || rowMouse.containsMouse || rowItem.pinned || pinButton.activeFocus)
            text: rowItem.pinned ? "★" : "☆"
            accessibleName: rowItem.pinned ? "Unpin " + rowItem.title : "Pin " + rowItem.title
            active: rowItem.pinned
            textColor: rowItem.pinned ? EmberTokens.accent : EmberTokens.textMuted
            minWidth: 24
            minHeight: 24
            enabled: !rowItem.unavailable
            focus: false
            activeFocusOnTab: false
            onClicked: rowItem.pinToggled()
        }
    }

    MouseArea {
        id: rowMouse
        anchors.fill: parent
        anchors.rightMargin: rowItem.showPinButton && rowItem.pinnable ? 34 : 0
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onEntered: rowItem.hovered()
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                if (!rowItem.unavailable && rowItem.pinnable) rowItem.pinToggled()
                return
            }
            if (!rowItem.unavailable) rowItem.activated()
        }
    }
}
