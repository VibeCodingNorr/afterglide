import QtQuick
import QtQuick.Layouts
import "."

// Karte für Desktop oder Sperrbildschirm: zeigt den Zustand und lässt die Quelle wählen
Card {
    id: root
    property string icon
    property string title
    property string text
    property var current: ({})          // { active, mode, video }
    property var videos: []
    signal apply(int mode, string video)

    Layout.fillWidth: true
    implicitHeight: col.implicitHeight + 40

    // Einträge: Aus, Live-Wasser, dann alle Videos
    readonly property var options: {
        const o = ["Aus (vorheriger Hintergrund)", "Live-Wasser"]
        for (const v of videos) o.push("Video: " + v.name)
        return o
    }
    function indexFor(state) {
        if (!state || !state.active) return 0
        if (state.mode === 0) return 1
        for (let i = 0; i < videos.length; i++)
            if (videos[i].path === state.video) return i + 2
        return 1
    }
    readonly property int currentIndex: indexFor(current)
    readonly property string statusText: {
        if (!current || !current.active) return "Aus"
        if (current.mode === 0) return "Live-Wasser"
        const p = current.video || ""
        return "Video: " + p.substring(p.lastIndexOf("/") + 1)
    }

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: 20
        spacing: 14

        RowLayout {
            spacing: 14
            Rectangle {
                implicitWidth: 40; implicitHeight: 40; radius: 10
                color: Theme.accentBg
                Icon { anchors.centerIn: parent; name: root.icon; size: 22; color: Theme.accentBright }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text { text: root.title; color: Theme.text; font.pixelSize: 16; font.weight: Font.DemiBold }
                Text { Layout.fillWidth: true; text: root.text; color: Theme.textDim; font.pixelSize: 12; wrapMode: Text.WordWrap }
            }
            Tag {
                text: root.statusText
                check: root.current && root.current.active
                fg: root.current && root.current.active ? Theme.accentBright : Theme.textDim
                bg: root.current && root.current.active ? Theme.accentBg : Theme.pill
            }
        }
        RowLayout {
            spacing: 10
            StyledCombo {
                id: combo
                Layout.fillWidth: true
                model: root.options
                currentIndex: root.currentIndex
                Connections {
                    target: root
                    function onCurrentIndexChanged() { combo.currentIndex = root.currentIndex }
                    function onOptionsChanged() { combo.currentIndex = root.currentIndex }
                }
            }
            PillButton {
                text: "Anwenden"
                style: "primary"
                enabled: combo.currentIndex !== root.currentIndex
                onClicked: {
                    const i = combo.currentIndex
                    if (i === 0) root.apply(-1, "")
                    else if (i === 1) root.apply(0, "")
                    else root.apply(1, root.videos[i - 2].path)
                }
            }
        }
    }
}
