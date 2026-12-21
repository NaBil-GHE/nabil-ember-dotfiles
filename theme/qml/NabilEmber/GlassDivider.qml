import QtQuick

Rectangle {
    property bool vertical: false

    implicitHeight: vertical ? 1 : EmberTokens.borderWidth
    implicitWidth: vertical ? EmberTokens.borderWidth : 1
    color: EmberTokens.borderSubtle
}
