pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import "../NabilEmber"

// Prominent, keyboard-first search input for the Ember Smart Launcher.
Rectangle {
    id: bar

    property string text: ""
    property string placeholderText: "Search apps, actions, files and settings…"
    property int resultCount: 0
    property bool showClear: text.length > 0
    readonly property bool inputFocused: field.activeFocus

    signal queryEdited(string text)
    signal accepted()
    signal escapePressed()
    signal upPressed()
    signal downPressed()
    signal tabPressed(bool backwards)
    signal pinShortcutPressed()
    signal clearRequested()

    implicitHeight: EmberTokens.controlHeightLarge + 8
    radius: EmberTokens.radiusMd
    color: EmberTokens.backgroundInset
    border.width: field.activeFocus ? EmberTokens.focusRingWidth : EmberTokens.borderWidth
    border.color: field.activeFocus
        ? EmberTokens.borderFocus
        : (searchMouse.containsMouse ? EmberTokens.borderHover : EmberTokens.borderRim)

    function focusInput() {
        field.forceActiveFocus()
    }

    function selectAllInput() {
        field.selectAll()
    }

    Behavior on border.color {
        enabled: EmberTokens.animFast > 0 && bar.visible
        ColorAnimation { duration: EmberTokens.animFast }
    }

    Kirigami.Icon {
        id: searchIcon
        anchors.left: parent.left
        anchors.leftMargin: EmberTokens.spaceMd + 2
        anchors.verticalCenter: parent.verticalCenter
        width: 20
        height: 20
        source: "search"
        fallback: "system-search"
        opacity: field.activeFocus ? 1 : 0.72
    }

    QQC2.TextField {
        id: field
        anchors.left: searchIcon.right
        anchors.leftMargin: EmberTokens.spaceSm
        anchors.right: clearButton.visible ? clearButton.left : parent.right
        anchors.rightMargin: EmberTokens.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height - 8
        text: bar.text
        color: EmberTokens.textPrimary
        placeholderTextColor: EmberTokens.textMuted
        placeholderText: bar.placeholderText
        selectionColor: EmberTokens.accent
        selectedTextColor: EmberTokens.textPrimary
        font.family: EmberTokens.fontUi
        font.pixelSize: EmberTokens.textLg
        font.weight: EmberTokens.weightMedium
        leftPadding: 0
        rightPadding: 0
        topPadding: 0
        bottomPadding: 0
        verticalAlignment: TextInput.AlignVCenter
        selectByMouse: true
        activeFocusOnTab: true
        Accessible.role: Accessible.EditableText
        Accessible.name: "Search applications, actions, files and settings"
        Accessible.description: bar.resultCount > 0
            ? bar.resultCount + " results available. Use Up and Down arrows to navigate, Enter to launch, Escape to close."
            : "Type to search. Use Tab to change category."

        background: Item {}

        onTextChanged: {
            if (bar.text !== text)
                bar.queryEdited(text)
        }

        Keys.onReturnPressed: function(event) {
            event.accepted = true
            bar.accepted()
        }
        Keys.onEnterPressed: function(event) {
            event.accepted = true
            bar.accepted()
        }
        Keys.onEscapePressed: function(event) {
            event.accepted = true
            bar.escapePressed()
        }
        Keys.onUpPressed: function(event) {
            event.accepted = true
            bar.upPressed()
        }
        Keys.onDownPressed: function(event) {
            event.accepted = true
            bar.downPressed()
        }
        Keys.onTabPressed: function(event) {
            event.accepted = true
            bar.tabPressed(false)
        }
        Keys.onBacktabPressed: function(event) {
            event.accepted = true
            bar.tabPressed(true)
        }
        Keys.onPressed: (event) => {
            if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_P) {
                event.accepted = true
                bar.pinShortcutPressed()
            }
        }
    }

    EmberCompactButton {
        id: clearButton
        visible: bar.showClear
        anchors.right: parent.right
        anchors.rightMargin: EmberTokens.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        height: 24
        text: "Clear"
        accessibleName: "Clear search"
        textColor: EmberTokens.textMuted
        onClicked: bar.clearRequested()
    }

    MouseArea {
        id: searchMouse
        anchors.fill: parent
        z: -1
        acceptedButtons: Qt.LeftButton
        hoverEnabled: true
        cursorShape: Qt.IBeamCursor
        onPressed: (mouse) => {
            field.forceActiveFocus()
            mouse.accepted = false
        }
    }
}
