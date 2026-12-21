pragma Singleton
import QtQuick
import org.kde.kirigami as Kirigami

QtObject {
    id: tokens

    // Optional preview overrides used by the standalone gallery.
    // Empty values preserve live Plasma/Kirigami behaviour.
    property string themeOverride: ""
    property string resourceMode: ""

    readonly property var themePalettes: ({
        ember: {
            label: "Ember",
            accent: "#FF3547",
            secondary: "#FF713D",
            deep: "#8D080D",
            background: "#0D0D11",
            statusOk: "#52D199",
            statusWarn: "#FF713D",
            statusDanger: "#FF3547"
        },
        ice: {
            label: "Obsidian Ice",
            accent: "#38BDF8",
            secondary: "#60A5FA",
            deep: "#0B4A6B",
            background: "#0D1117",
            statusOk: "#34D399",
            statusWarn: "#FBBF24",
            statusDanger: "#F87171"
        },
        nordic: {
            label: "Nordic",
            accent: "#88C0D0",
            secondary: "#81A1C1",
            deep: "#434C5E",
            background: "#2E3440",
            statusOk: "#A3BE8C",
            statusWarn: "#EBCB8B",
            statusDanger: "#BF616A"
        },
        minimal: {
            label: "Minimal",
            accent: "#3DAEE9",
            secondary: "#93C5FD",
            deep: "#1D4F6B",
            background: "#1B1E20",
            statusOk: "#27AE60",
            statusWarn: "#F67400",
            statusDanger: "#DA4453"
        }
    })

    function normalizeTheme(id) {
        const key = String(id || "").toLowerCase()
        return themePalettes[key] ? key : "ember"
    }

    function themePalette(id) {
        return themePalettes[normalizeTheme(id)]
    }

    readonly property string themeId: themeOverride !== "" ? normalizeTheme(themeOverride) : "ember"
    readonly property var activeThemePalette: themePalettes[themeId]
    readonly property bool themePreview: themeOverride !== ""

    // Core Nabil Ember visual identity (preserved token names)
    readonly property color charcoal: themePreview ? activeThemePalette.background : "#0D0D11"
    readonly property color deepRed: themePreview ? activeThemePalette.deep : "#8D080D"
    readonly property color crimson: themePreview ? activeThemePalette.accent : Kirigami.Theme.highlightColor
    readonly property color orangeGlow: themePreview ? activeThemePalette.secondary : "#FF713D"

    // Semantic accent aliases
    readonly property color accent: crimson
    readonly property color accentHover: orangeGlow
    readonly property color accentPressed: deepRed
    readonly property color accentSubtle: surfaceSelected

    // Background & surface hierarchy (levels 1 = compact, 2 = popup/card, 3 = elevated)
    readonly property color backgroundBase: charcoal
    readonly property color backgroundInset: "#101015"
    readonly property color surfaceGlass: "#EA17171D"
    readonly property color surfacePanel: "#CC22222B"
    readonly property color surfaceCard: "#CC22222B"
    readonly property color surfaceTrack: "#25232C"
    readonly property color surfaceHover: "#17FFFFFF"
    readonly property color surfacePressed: Qt.alpha(deepRed, 0.55)
    readonly property color surfaceActive: Qt.alpha(crimson, 0.22)
    readonly property color surfaceSelected: surfaceActive
    readonly property color surfaceDisabled: "#0DFFFFFF"
    readonly property color surfaceLevel1: surfacePanel
    readonly property color surfaceLevel2: surfaceGlass
    readonly property color surfaceLevel3: surfaceCard
    readonly property color surfaceElevated: surfaceLevel3

    // Controlled glass opacity scale (companion values for the surface tokens)
    readonly property real glassOpacityCompact: 0.80
    readonly property real glassOpacityPopup: 0.92
    readonly property real glassOpacityElevated: 0.80

    // Borders
    readonly property color borderSubtle: "#1FFFFFFF"
    readonly property color borderRim: "#33FFFFFF"
    readonly property color borderHover: Qt.alpha(orangeGlow, 0.65)
    readonly property color borderActive: crimson
    readonly property color borderFocus: themePreview ? activeThemePalette.secondary : "#FF713D"
    readonly property color borderDisabled: "#14FFFFFF"
    readonly property color specularTop: "#12FFFFFF"
    readonly property color specularMid: "#08FFFFFF"
    readonly property color specularEdge: "#0AFFFFFF"

    // Text hierarchy
    readonly property color textPrimary: "#FFFFFF"
    readonly property color textSecondary: "#F2F2F5"
    readonly property color textMuted: "#92929F"
    readonly property color textDisabled: "#6B6B78"
    readonly property color textInverse: "#0D0D11"
    readonly property color textAccent: crimson
    readonly property color textDanger: "#FF8791"

    // Status colors
    readonly property color statusOk: themePreview ? activeThemePalette.statusOk : "#52D199"
    readonly property color statusWarn: themePreview ? activeThemePalette.statusWarn : "#FF713D"
    readonly property color statusDanger: themePreview ? activeThemePalette.statusDanger : "#FF3547"
    readonly property color statusInfo: crimson
    readonly property color statusHighlight: orangeGlow
    readonly property color statusNeutral: textMuted

    // Typography
    readonly property string fontUi: "Ubuntu Sans"
    readonly property string fontMono: "JetBrains Mono"
    readonly property int textXs: 10
    readonly property int textSm: 12
    readonly property int textMd: 13
    readonly property int textLg: 15
    readonly property int textXl: 22
    readonly property int text2xl: 28

    // Semantic typography styles
    readonly property int typeDisplay: 26
    readonly property int typeHeading: 19
    readonly property int typeTitle: 14
    readonly property int typeBody: textMd
    readonly property int typeCaption: 11
    readonly property int typeMetric: textMd
    readonly property int typeMetricCompact: textSm
    readonly property int weightLight: Font.Light
    readonly property int weightRegular: Font.Normal
    readonly property int weightMedium: Font.Medium
    readonly property int weightDemiBold: Font.DemiBold
    readonly property int weightBold: Font.Bold
    readonly property real trackingTight: -0.2
    readonly property real trackingNormal: 0
    readonly property real trackingWide: 1.4

    // Spacing & corner radii
    readonly property int spaceXs: 4
    readonly property int spaceSm: 8
    readonly property int spaceMd: 12
    readonly property int spaceLg: 16
    readonly property int spaceXl: 24
    readonly property int space2xl: 32
    readonly property int radiusXs: 4
    readonly property int radiusSm: 8
    readonly property int radiusMd: 12
    readonly property int radiusLg: 18
    readonly property int radiusXl: 24
    readonly property int radiusPill: 999

    // Component dimensions
    readonly property int borderWidth: 1
    readonly property int focusRingWidth: 2
    readonly property int controlHeightCompact: 28
    readonly property int controlHeight: 34
    readonly property int controlHeightLarge: 44
    readonly property int compactButtonMinWidth: 20
    readonly property int compactButtonMinHeight: 20
    readonly property int iconButtonSize: 30
    readonly property int pillHeight: 30
    readonly property int popupPadding: 14
    readonly property int cardPadding: 12
    readonly property int sectionSpacing: 8
    readonly property int sliderTrackHeight: 6
    readonly property int sliderHandleSize: 16
    readonly property int progressHeight: 7
    readonly property int toggleWidth: 38
    readonly property int toggleHeight: 22
    readonly property int toggleKnobSize: 16
    readonly property int statusDotSize: 7

    // Restrained animation timings (set resourceMode="low" or reduced motion to disable)
    readonly property bool lowResource: resourceMode === "low"
        ? true
        : (resourceMode === "balanced" ? false : Kirigami.Units.longDuration === 0)
    readonly property int animFast: lowResource ? 0 : 120
    readonly property int animNormal: lowResource ? 0 : 180
    readonly property int animSlow: lowResource ? 0 : 240
    readonly property int animPress: lowResource ? 0 : 80

    function statusColor(status) {
        switch (status) {
        case "ok": return statusOk
        case "warn": return statusWarn
        case "danger": return statusDanger
        case "accent": return accent
        case "info": return statusInfo
        case "highlight": return statusHighlight
        case "deep": return deepRed
        default: return statusNeutral
        }
    }
}
