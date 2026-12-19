import QtQuick

Rectangle {
    id: root
    color: "#0D0D11"

    property int stage: 0

    Column {
        anchors.centerIn: parent
        spacing: 22
        opacity: 0
        NumberAnimation on opacity {
            from: 0; to: 1; duration: 1200
            easing.type: Easing.OutCubic
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6
            Repeater {
                model: [24, 48, 34]
                Rectangle {
                    required property int index
                    required property int modelData
                    width: 9; height: modelData; radius: 4.5
                    y: 48 - height
                    rotation: 22
                    color: ["#FF713D", "#FF3547", "#A51A32"][index]
                }
            }
        }
        Text {
            text: "Nabil Ember"
            font.family: "Ubuntu Sans"
            font.pixelSize: 25
            font.weight: Font.Medium
            color: "#F2F2F5"
            anchors.horizontalCenter: parent.horizontalCenter
        }
        Rectangle {
            width: 176; height: 3; radius: 1.5
            color: "#22222B"
            Rectangle {
                width: parent.width * Math.min(1, Math.max(0, root.stage / 6))
                height: parent.height; radius: 1.5
                color: "#FF3547"
                Behavior on width { NumberAnimation { duration: 180 } }
            }
        }
    }
}
