pragma Singleton
import QtQuick
import org.kde.kirigami as Kirigami

QtObject {
    id: tokens

    // Core Nabil Ember visual identity
    readonly property color charcoal: "#0D0D11"
    readonly property color deepRed: "#8D080D"
    readonly property color crimson: Kirigami.Theme.highlightColor
    readonly property color orangeGlow: "#FF713D"

    // Semantic surfaces & borders (lightweight Liquid Glass)
    readonly property color surfaceGlass: "#EA17171D"
    readonly property color surfacePanel: "#CC22222B"
    readonly property color surfaceCard: "#CC22222B"
    readonly property color surfaceTrack: "#25232C"
    readonly property color surfaceHover: "#17FFFFFF"
    readonly property color surfaceActive: Qt.alpha(crimson, 0.22)

    readonly property color borderSubtle: "#1FFFFFFF"
    readonly property color borderRim: "#33FFFFFF"
    readonly property color borderFocus: "#FF713D"
    readonly property color specularTop: "#12FFFFFF"
    readonly property color specularMid: "#08FFFFFF"
    readonly property color specularEdge: "#0AFFFFFF"

    // Text hierarchy
    readonly property color textPrimary: "#FFFFFF"
    readonly property color textSecondary: "#F2F2F5"
    readonly property color textMuted: "#92929F"
    readonly property color statusOk: "#52D199"
    readonly property color statusWarn: "#FF713D"
    readonly property color statusDanger: "#FF3547"

    // Typography
    readonly property string fontUi: "Ubuntu Sans"
    readonly property string fontMono: "JetBrains Mono"
    readonly property int textXs: 10
    readonly property int textSm: 12
    readonly property int textMd: 13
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
    readonly property bool lowResource: Kirigami.Units.longDuration === 0
    readonly property int animFast: lowResource ? 0 : 120
    readonly property int animNormal: lowResource ? 0 : 180
}
