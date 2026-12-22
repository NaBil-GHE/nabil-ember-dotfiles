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
    property int panelWidth: 432
    property int panelHeight: 0
    property bool smokeTest: false
    property string screenshotPath: ""
    property bool keyboardSmoke: false
    property var panelItem: null

    width: 600
    height: 860
    minimumWidth: 340
    minimumHeight: 480
    visible: true
    title: "Ember Launcher Preview"
    color: EmberTokens.charcoal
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
        const panelWidthArg = parseInt(win.argValue("--panel-width="), 10)
        if (Number.isFinite(panelWidthArg) && panelWidthArg >= 240)
            win.panelWidth = panelWidthArg
        const panelHeightArg = parseInt(win.argValue("--panel-height="), 10)
        if (Number.isFinite(panelHeightArg) && panelHeightArg > 0)
            win.panelHeight = panelHeightArg
        const widthArg = parseInt(win.argValue("--width="), 10)
        if (Number.isFinite(widthArg) && widthArg >= 320)
            win.width = widthArg
        const heightArg = parseInt(win.argValue("--height="), 10)
        if (Number.isFinite(heightArg) && heightArg >= 480)
            win.height = heightArg

        win.screenshotPath = win.argValue("--screenshot=")
        EmberTokens.themeOverride = win.previewTheme
        EmberTokens.resourceMode = win.lowResourceMode ? "low" : "balanced"
        console.log("LAUNCHER_PREVIEW_READY")
        if (win.smokeTest)
            smokeTimer.start()
        if (win.screenshotPath !== "")
            shotTimer.start()
        win.panelItem = panelLoader.item
        if (win.keyboardSmoke) {
            if (win.panelItem) win.panelItem.focusSearch()
            keyboardTimer.start()
        }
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
        interval: 900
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

    // Small keyboard smoke loop used only by offscreen validation.
    Timer {
        id: keyboardTimer
        interval: 140
        repeat: true
        property int step: 0
        onTriggered: {
            const panel = win.panelItem
            if (!panel) {
                Qt.quit()
                return
            }
            if (win.keyboardSmoke) {
                const sequence = ["d", "o", "l", "p", "h", "i", "n"]
                if (step < sequence.length) {
                    panel.queryEditRequested(sequence[step])
                    step += 1
                    return
                }
                if (step === sequence.length) {
                    panel.queryEditRequested("dolphin")
                    panel.stepCategory(1)
                    panel.stepCategory(-1)
                    step += 1
                    return
                }
                if (step === sequence.length + 1) {
                    panel.moveSelection(1)
                    panel.moveSelection(-1)
                    console.log("LAUNCHER_KEYBOARD_SMOKE results=" + panel.resultCount()
                        + " selected=" + panel.currentSelection())
                    step += 1
                    return
                }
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
                    id: panelLoader
                    Layout.fillWidth: true
                    sourceComponent: previewComponent
                }
            }
        }
    }

    Component {
        id: previewComponent

        LauncherPreview {
            previewTheme: win.previewTheme
            lowResourceMode: win.lowResourceMode
            scenario: win.scenario
            showControls: win.showControls
            panelWidth: win.panelWidth
            panelHeight: win.panelHeight
            onThemeRequested: (id) => win.previewTheme = id
            onLowResourceRequested: (low) => win.lowResourceMode = low
            onScenarioRequested: (id) => win.scenario = id
            onPanelWidthRequested: (width) => win.panelWidth = width
        }
    }
}
