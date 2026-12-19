import QtQuick
import org.kde.notificationmanager as Notifications
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "NabilEmber"

PlasmoidItem {
    id: root
    readonly property bool quiet: Notifications.Server.inhibited

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    property date now: new Date()
    Timer {
        interval: Math.max(1000, (60 - root.now.getSeconds()) * 1000 + 40)
        running: root.visible && !root.quiet
        repeat: true
        onTriggered: root.now = new Date()
    }
    onQuietChanged: if (!quiet) now = new Date()
    onVisibleChanged: if (visible) now = new Date()
    fullRepresentation: Item {
        Layout.minimumWidth: 210
        Layout.minimumHeight: 110
        Layout.preferredWidth: 300
        Layout.preferredHeight: 144
        Column {
            anchors.centerIn: parent
            visible: !root.quiet
            spacing: 2
            Text {
                text: Qt.formatTime(root.now, "hh:mm")
                color: EmberTokens.textPrimary
                font.family: EmberTokens.fontUi
                font.pixelSize: Math.min(84, parent.parent.width * 0.28)
                font.weight: Font.Light
                style: Text.Raised
                styleColor: "#990D0D11"
            }
            Text {
                text: Qt.formatDate(root.now, "dddd, d MMMM")
                color: EmberTokens.textPrimary
                font.family: EmberTokens.fontUi
                font.pixelSize: 16
                style: Text.Raised
                styleColor: "#990D0D11"
            }
        }
    }
}
