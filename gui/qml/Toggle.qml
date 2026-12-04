import QtQuick
import QtQuick.Layouts
import "."

// Schalter mit Titel und Erklärung
Item {
    id: root
    property string title
    property string text
    property bool checked: false
    signal toggled(bool value)

    Layout.fillWidth: true
    implicitHeight: Math.max(44, col.implicitHeight + 8)

    RowLayout {
        anchors.fill: parent
        spacing: 16
        ColumnLayout {
            id: col
            Layout.fillWidth: true
            spacing: 2
            Text { text: root.title; color: Theme.text; font.pixelSize: 14; font.weight: Font.DemiBold }
            Text {
                visible: root.text !== ""
                Layout.fillWidth: true
                text: root.text
                color: Theme.textDim
                font.pixelSize: 12
                wrapMode: Text.WordWrap
            }
        }
        Rectangle {
            implicitWidth: 44
            implicitHeight: 24
            radius: 12
            color: root.checked ? Theme.accent : Theme.pill
            Behavior on color { ColorAnimation { duration: 150 } }
            Rectangle {
                width: 18; height: 18; radius: 9
                y: 3
                x: root.checked ? parent.width - width - 3 : 3
                color: root.checked ? Theme.accentInk : Theme.textDim
                Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: { root.checked = !root.checked; root.toggled(root.checked) }
            }
        }
    }
}
