import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "."

// Ein Video aus der Bibliothek: Vorschaubild (spielt beim Darüberfahren), Infos, Aktionen
Card {
    id: root
    property var video: ({})
    property bool usedOnDesktop: false
    property bool usedOnLock: false
    signal useFor(string target)
    property bool busy: false
    signal remove()
    signal reloop(real crossfade)   // <= 0: pendulum

    readonly property string loopText: {
        const l = root.video.loop || ""
        return l === "pendel" ? "Pendel" : l !== "" ? "Überblenden " + l + " s" : "Schleife"
    }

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
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Text {
                Layout.fillWidth: true
                text: root.loopText + "  ·  " + (root.video.width || "?") + " × " + (root.video.height || "?")
                      + "  ·  " + Math.round(root.video.sizeMb || 0) + " MB"
                color: Theme.textDim
                font.pixelSize: 12
                elide: Text.ElideRight
            }
            Text {
                text: "Schleife ändern …"
                color: !root.video.source || root.busy ? Theme.textFaint
                       : changeMouse.containsMouse ? Theme.accentBright : Theme.accent
                font.pixelSize: 12
                font.weight: Font.DemiBold
                MouseArea {
                    id: changeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !root.busy
                    cursorShape: root.video.source ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: if (root.video.source) loopPopup.open()
                }
                ToolTip.visible: changeMouse.containsMouse && !root.video.source
                ToolTip.text: "Original nicht mehr vorhanden. Die Art der Schleife lässt sich nur aus dem Original-Clip neu erzeugen."
                ToolTip.delay: 300
            }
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

    Popup {
        id: loopPopup
        x: 12
        width: root.width - 24
        y: root.height - height - 12
        padding: 16
        modal: true
        background: Rectangle { color: Theme.card; radius: Theme.radius; border.color: Theme.border }
        contentItem: ColumnLayout {
            spacing: 10
            Text { text: "Schleife neu erzeugen"; color: Theme.text; font.pixelSize: 14; font.weight: Font.DemiBold }
            Text {
                Layout.fillWidth: true
                text: "Aus „" + (root.video.sourceName || "") + "“. Die bisherige Datei wird ersetzt."
                color: Theme.textDim; font.pixelSize: 12; wrapMode: Text.WordWrap
            }
            Text { text: "Überblenden"; color: Theme.textDim; font.pixelSize: 12 }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [2, 3, 5, 8]
                    PillButton {
                        required property var modelData
                        text: modelData + " s"
                        implicitHeight: 30
                        style: root.video.loop === String(modelData) ? "primary" : "pill"
                        onClicked: { loopPopup.close(); root.reloop(modelData) }
                    }
                }
            }
            Text { text: "oder"; color: Theme.textDim; font.pixelSize: 12 }
            PillButton {
                text: "Pendel"
                implicitHeight: 30
                style: root.video.loop === "pendel" ? "primary" : "pill"
                onClicked: { loopPopup.close(); root.reloop(0) }
            }
        }
    }
}
