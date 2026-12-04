import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "."

// Regler mit Titel und Wertanzeige
ColumnLayout {
    id: root
    property string title
    property alias from: slider.from
    property alias to: slider.to
    property alias stepSize: slider.stepSize
    property alias value: slider.value
    property string suffix: ""
    property int decimals: 2
    Layout.fillWidth: true
    spacing: 6

    RowLayout {
        Text { Layout.fillWidth: true; text: root.title; color: Theme.textDim; font.pixelSize: 13 }
        Text {
            text: slider.value.toLocaleString(Qt.locale(), "f", root.decimals) + root.suffix
            color: Theme.text; font.pixelSize: 13; font.weight: Font.DemiBold
        }
    }
    Slider {
        id: slider
        Layout.fillWidth: true
        background: Rectangle {
            x: slider.leftPadding
            y: slider.topPadding + slider.availableHeight / 2 - height / 2
            width: slider.availableWidth
            height: 6
            radius: 3
            color: Theme.pill
            Rectangle {
                width: slider.visualPosition * parent.width
                height: parent.height
                radius: 3
                color: Theme.accent
            }
        }
        handle: Rectangle {
            x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
            y: slider.topPadding + slider.availableHeight / 2 - height / 2
            width: 18; height: 18; radius: 9
            color: slider.pressed ? Theme.accentBright : Theme.text
            border.color: Theme.accent
            border.width: 2
        }
    }
}
