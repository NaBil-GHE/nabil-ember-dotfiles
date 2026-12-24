pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../qml/NabilEmber"

ApplicationWindow {
    id: win

    property string scenario: "normal"
    property string previewTheme: "ember"
    property bool lowResourceMode: false
    property bool showControls: true
    property int panelHeight: 720
    property bool smokeTest: false
    property bool keyboardSmoke: false
    property string screenshotPath: ""
    property var previewItem: null

    width: 1160
    height: 900
    minimumWidth: 700
    minimumHeight: 520
    visible: true
    title: "Ember Settings Preview"
    color: EmberTokens.backgroundBase
    font.family: EmberTokens.fontUi

    function argValue(prefix) {
        const args = Qt.application.arguments
        for (let i = 0; i < args.length; ++i) {
            if (args[i].indexOf(prefix) === 0)
                return args[i].slice(prefix.length)
        }
        return ""
    }

    Component.onCompleted: {
        const args = Qt.application.arguments
        win.smokeTest = args.indexOf("--smoke") !== -1
        win.keyboardSmoke = args.indexOf("--keyboard-smoke") !== -1
        if (args.indexOf("--no-controls") !== -1)
            win.showControls = false
        if (args.indexOf("--low-resource") !== -1)
            win.lowResourceMode = true

        const scenarioArg = win.argValue("--scenario=")
        if (scenarioArg !== "")
            win.scenario = scenarioArg
        const themeArg = win.argValue("--theme=")
        if (themeArg !== "")
            win.previewTheme = themeArg
        const panelHeightArg = parseInt(win.argValue("--panel-height="), 10)
        if (Number.isFinite(panelHeightArg) && panelHeightArg >= 320)
            win.panelHeight = panelHeightArg
        const widthArg = parseInt(win.argValue("--width="), 10)
        if (Number.isFinite(widthArg) && widthArg >= 560)
            win.width = widthArg
        const heightArg = parseInt(win.argValue("--height="), 10)
        if (Number.isFinite(heightArg) && heightArg >= 480)
            win.height = heightArg

        win.screenshotPath = win.argValue("--screenshot=")
        EmberTokens.themeOverride = win.previewTheme
        EmberTokens.resourceMode = win.lowResourceMode ? "low" : "balanced"
        console.log("SETTINGS_PREVIEW_READY")
        win.previewItem = previewLoader.item
        if (win.keyboardSmoke)
            keyboardTimer.start()
        else if (win.smokeTest)
            smokeTimer.start()
        if (win.screenshotPath !== "")
            shotTimer.start()
    }

    onPreviewThemeChanged: {
        if (EmberTokens.themeOverride !== previewTheme)
            EmberTokens.themeOverride = previewTheme
    }

    onLowResourceModeChanged: {
        const mode = lowResourceMode ? "low" : "balanced"
        if (EmberTokens.resourceMode !== mode)
            EmberTokens.resourceMode = mode
    }

    Timer {
        id: smokeTimer
        interval: 900
        onTriggered: Qt.quit()
    }

    Timer {
        id: shotTimer
        interval: 1100
        onTriggered: {
            captureRoot.grabToImage(function(result) {
                if (result.saveToFile(win.screenshotPath))
                    console.log("SCREENSHOT_SAVED " + win.screenshotPath)
                else
                    console.error("SCREENSHOT_FAILED " + win.screenshotPath)
                Qt.quit()
            })
        }
    }

    // Isolated offscreen keyboard smoke: walks pages with the production
    // navigation, toggles pending selections and verifies no live commands run.
    Timer {
        id: keyboardTimer
        interval: 140
        repeat: true
        property int step: 0
        readonly property var pageOrder: [
            "appearance", "desktop", "widgets", "launcher",
            "performance", "backup", "about", "overview"
        ]
        onTriggered: {
            const preview = win.previewItem
            if (!preview || !preview.panel) {
                Qt.quit()
                return
            }
            const panel = preview.panel
            if (step < pageOrder.length) {
                const page = pageOrder[step]
                if (!preview.panel.focusNavigationPage
                        || !preview.panel.focusNavigationPage("overview")) {
                    Qt.quit()
                    return
                }
                preview.navigateTo(page)
                step += 1
                return
            }
            if (step === pageOrder.length) {
                preview.navigateTo("appearance")
                preview.selectTheme(preview.nextTheme(preview.activeTheme))
                if (!preview.pendingTheme || preview.pendingTheme === preview.activeTheme) {
                    console.error("SETTINGS_KEYBOARD_SMOKE_FAILED pending theme")
                    Qt.quit()
                    return
                }
                preview.cancelTheme()
                preview.navigateTo("performance")
                preview.selectPerformance("low")
                preview.applyPerformance()
                preview.navigateTo("launcher")
                preview.toggleHistory(false)
                preview.toggleHistory(true)
                preview.navigateTo("backup")
                preview.chooseWallpaper(3)
                console.log("SETTINGS_KEYBOARD_SMOKE page=" + preview.currentPage
                    + " theme=" + preview.activeTheme
                    + " performance=" + preview.activePerformance
                    + " history=" + preview.launcherHistoryEnabled
                    + " actions=" + preview.lastAction)
                step += 1
                return
            }
            Qt.quit()
        }
    }

    Item {
        id: captureRoot
        anchors.fill: parent

        Flickable {
            anchors.fill: parent
            contentWidth: width
            contentHeight: previewColumn.implicitHeight + EmberTokens.spaceXl * 2
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: previewColumn
                x: EmberTokens.spaceXl
                y: EmberTokens.spaceXl
                width: win.width - EmberTokens.spaceXl * 2
                spacing: EmberTokens.spaceLg

                Loader {
                    id: previewLoader
                    Layout.fillWidth: true
                    sourceComponent: previewComponent
                }
            }
        }
    }

    Component {
        id: previewComponent

        SettingsPreview {
            previewTheme: win.previewTheme
            lowResourceMode: win.lowResourceMode
            scenario: win.scenario
            showControls: win.showControls
            panelHeight: win.panelHeight
            onThemeRequested: (id) => win.previewTheme = id
            onLowResourceRequested: (low) => win.lowResourceMode = low
            onScenarioRequested: (id) => win.scenario = id
        }
    }
}
