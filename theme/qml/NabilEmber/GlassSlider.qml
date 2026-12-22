import QtQuick
import QtQuick.Controls as QQC2

QQC2.Slider {
    id: slider

    property bool compact: false

    hoverEnabled: true
    padding: 0
    activeFocusOnTab: true
    implicitWidth: 200
    implicitHeight: Math.max(EmberTokens.controlHeightCompact, EmberTokens.sliderHandleSize + EmberTokens.spaceSm)

    background: Rectangle {
        x: 0
        y: (slider.availableHeight - height) / 2
        width: slider.width
        height: EmberTokens.sliderTrackHeight
        radius: height / 2
        color: EmberTokens.surfaceTrack
        border.color: slider.activeFocus && slider.enabled ? EmberTokens.borderFocus : EmberTokens.borderSubtle
        border.width: slider.activeFocus && slider.enabled ? EmberTokens.focusRingWidth : EmberTokens.borderWidth

        Rectangle {
            width: parent.width * slider.visualPosition
            height: parent.height
            radius: parent.radius
            color: "transparent"
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: EmberTokens.deepRed }
                GradientStop { position: 1.0; color: EmberTokens.accent }
            }
        }
    }

    handle: Rectangle {
        x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
        y: slider.topPadding + (slider.availableHeight - height) / 2
        width: EmberTokens.sliderHandleSize
        height: width
        radius: width / 2
        color: !slider.enabled
            ? EmberTokens.textDisabled
            : (slider.pressed ? EmberTokens.accentPressed : EmberTokens.accent)
        border.color: !slider.enabled
            ? EmberTokens.borderDisabled
            : (slider.activeFocus ? EmberTokens.borderFocus : EmberTokens.borderRim)
        border.width: slider.activeFocus && slider.enabled ? EmberTokens.focusRingWidth : EmberTokens.borderWidth

        Behavior on color {
            enabled: EmberTokens.animFast > 0 && slider.visible
            ColorAnimation { duration: EmberTokens.animFast }
        }
    }
}
