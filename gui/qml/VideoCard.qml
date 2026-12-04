import QtQuick
import QtQuick.Layouts
import "."

// Ein Video aus der Bibliothek: Vorschaubild (spielt beim Darüberfahren), Infos, Aktionen
Card {
    id: root
    property var video: ({})
    property bool usedOnDesktop: false
    property bool usedOnLock: false
    signal useFor(string target)
    signal remove()

    hovered: hover.hovered
    implicitHeight: col.implicitHeight + 24

    HoverHandler { id: hover }

    function fmtDuration(s) {
        const m = Math.floor(s / 60), r = Math.round(s % 60)
        return m + ":" + (r < 10 ? "0" : "") + r
    }

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: width * 9 / 16
            radius: 8
            color: Theme.sidebar
            clip: true
            Image {
                anchors.fill: parent
                source: root.video.thumb || ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: !preview.visible
            }
            LivePreview {
                id: preview
                anchors.fill: parent
                visible: hover.hovered
                running: visible
                video: visible ? root.video.path : ""
            }
            Row {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.margins: 8
                spacing: 6
                Tag { visible: root.usedOnDesktop; text: "Desktop"; check: true }
                Tag { visible: root.usedOnLock; text: "Sperrbildschirm"; check: true }
            }
            Rectangle {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 8
                radius: 6
                color: Qt.rgba(0, 0, 0, 0.55)
                implicitWidth: dur.implicitWidth + 12
                implicitHeight: 20
                Text { id: dur; anchors.centerIn: parent; text: root.fmtDuration(root.video.duration || 0); color: "white"; font.pixelSize: 11 }
            }
        }

        Text {
            Layout.fillWidth: true
            text: root.video.name || ""
            color: Theme.text
            font.pixelSize: 14
            font.weight: Font.DemiBold
            elide: Text.ElideMiddle
        }
        Text {
            text: (root.video.width || "?") + " × " + (root.video.height || "?") + "  ·  "
                  + Math.round(root.video.sizeMb || 0) + " MB"
            color: Theme.textDim
            font.pixelSize: 12
        }
        RowLayout {
            spacing: 8
            PillButton { text: "Desktop"; icon: "desktop_windows"; implicitHeight: 30; onClicked: root.useFor("desktop") }
            PillButton { text: "Sperren"; icon: "lock"; implicitHeight: 30; onClicked: root.useFor("lock") }
            PillButton { text: "Anmelden"; icon: "login"; implicitHeight: 30; onClicked: root.useFor("login") }
            Item { Layout.fillWidth: true }
            Rectangle {
                implicitWidth: 30; implicitHeight: 30; radius: 15
                color: delMouse.containsMouse ? Theme.dangerBg : "transparent"
                Icon { anchors.centerIn: parent; name: "delete"; size: 18; color: delMouse.containsMouse ? Theme.danger : Theme.textDim }
                MouseArea { id: delMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.remove() }
            }
        }
    }
}
