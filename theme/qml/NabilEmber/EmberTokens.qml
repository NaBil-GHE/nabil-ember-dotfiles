pragma Singleton
import QtQuick

QtObject {
    id: tokens

    // Core Nabil Ember visual identity
    readonly property color charcoal: "#151419"
    readonly property color deepRed: "#8D080D"
    readonly property color crimson: "#EF2929"
    readonly property color orangeGlow: "#FF651C"

    // Semantic surfaces & borders (lightweight Liquid Glass)
    readonly property color surfaceGlass: "#A8151419"
    readonly property color surfacePanel: "#CC151419"
    readonly property color surfaceCard: "#B81C1A22"
    readonly property color surfaceTrack: "#25232C"
    readonly property color surfaceHover: "#38EF2929"
    readonly property color surfaceActive: "#48EF2929"

    readonly property color borderSubtle: "#558D080D"
    readonly property color borderRim: "#88EF2929"
    readonly property color borderFocus: "#FF651C"
    readonly property color specularTop: "#24FFFFFF"
    readonly property color specularMid: "#08FFFFFF"
    readonly property color specularEdge: "#22FFFFFF"

    // Text hierarchy
    readonly property color textPrimary: "#FFFFFF"
    readonly property color textSecondary: "#F0EBEE"
    readonly property color textMuted: "#9C959E"
    readonly property color statusOk: "#52D199"
    readonly property color statusWarn: "#FF651C"
    readonly property color statusDanger: "#EF2929"

    // Typography
    readonly property string fontUi: "Ubuntu Sans"
    readonly property string fontMono: "Hack"
    readonly property int textXs: 10
    readonly property int textSm: 11
    readonly property int textMd: 12
    readonly property int textLg: 15
    readonly property int textXl: 22

    // Spacing & corner radii
    readonly property int spaceXs: 4
    readonly property int spaceSm: 8
    readonly property int spaceMd: 12
    readonly property int spaceLg: 16
    readonly property int radiusSm: 8
    readonly property int radiusMd: 12
    readonly property int radiusLg: 18

    // Restrained animation timings (set lowResource=true to disable)
    property bool lowResource: false
    readonly property int animFast: lowResource ? 0 : 120
    readonly property int animNormal: lowResource ? 0 : 180
}
