// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs
import QtQuick.Layouts
import "."

ApplicationWindow {
    id: win
    title: "Afterglide"
    width: 1240
    height: 860
    minimumWidth: 980
    minimumHeight: 640
    visible: true
    color: Theme.bg

    property string page: startPage

    palette {
        window: Theme.bg
        windowText: Theme.text
        base: Theme.card
        text: Theme.text
        button: Theme.pill
        buttonText: Theme.text
        highlight: Theme.accent
        highlightedText: Theme.accentInk
        placeholderText: Theme.textDim
    }

    Connections {
        target: backend
        function onMessage(text, error) { toast.show(text, error) }
    }

    readonly property var s: backend.settings
    readonly property bool pluginMissing: !backend.plugin.user
    readonly property bool pluginOutdated: !!backend.plugin.user && !!backend.plugin.bundled
                                           && backend.plugin.user !== backend.plugin.bundled
    // Was im Banner läuft: Video vom Sperrbildschirm, sonst vom Desktop, sonst Live-Wasser
    readonly property string heroVideo: backend.lock.active && backend.lock.mode === 1 ? backend.lock.video
                                      : backend.desktop.active && backend.desktop.mode === 1 ? backend.desktop.video : ""

    function videoName(p) { return p ? p.substring(p.lastIndexOf("/") + 1) : "" }

    FileDialog {
        id: importDialog
        title: "Video importieren"
        nameFilters: ["Videos (*.mp4 *.webm *.mkv *.mov)"]
        onAccepted: win.startImport(selectedFile)
    }

    function loopLabel(l) {
        return l === "pendel" ? "Pendel" : l ? "Überblenden " + l + " s" : "Art unbekannt"
    }

    // Before importing, look whether this clip is already in the library.
    function startImport(file) {
        const existing = backend.loopsFrom(file)
        if (existing.length === 0)
            return backend.importVideo(file, videosPage.crossfade)
        const wanted = videosPage.crossfade > 0 ? String(videosPage.crossfade) : "pendel"
        for (const e of existing) {
            if (e.loop === wanted)
                return toast.show("Diese Schleife gibt es schon: " + e.name, false)
        }
        duplicateDialog.file = file
        duplicateDialog.existing = existing[0]
        duplicateDialog.open()
    }

    Popup {
        id: duplicateDialog
        property url file
        property var existing: ({})
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: 460
        padding: 22
        modal: true
        background: Rectangle { color: Theme.card; radius: Theme.radius; border.color: Theme.border }
        contentItem: ColumnLayout {
            spacing: 12
            Text {
                Layout.fillWidth: true
                text: "„" + win.videoName(String(duplicateDialog.file)) + "“ ist schon in der Bibliothek"
                color: Theme.text; font.pixelSize: 16; font.weight: Font.DemiBold; wrapMode: Text.WordWrap
            }
            Text {
                Layout.fillWidth: true
                text: "als " + (duplicateDialog.existing.name || "") + " (" + win.loopLabel(duplicateDialog.existing.loop) + "). "
                      + "Du hast " + win.loopLabel(videosPage.crossfade > 0 ? String(videosPage.crossfade) : "pendel") + " gewählt."
                color: Theme.textDim; font.pixelSize: 13; wrapMode: Text.WordWrap
            }
            Text {
                Layout.fillWidth: true
                text: "Ersetzen erzeugt die vorhandene Schleife in der neuen Art. Zusätzlich anlegen behält beide."
                color: Theme.textFaint; font.pixelSize: 12; wrapMode: Text.WordWrap
            }
            RowLayout {
                Layout.topMargin: 6
                spacing: 8
                Item { Layout.fillWidth: true }
                PillButton { text: "Abbrechen"; onClicked: duplicateDialog.close() }
                PillButton {
                    text: "Zusätzlich anlegen"
                    onClicked: { duplicateDialog.close(); backend.importVideo(duplicateDialog.file, videosPage.crossfade) }
                }
                PillButton {
                    text: "Ersetzen"; style: "primary"
                    onClicked: { duplicateDialog.close(); backend.reloop(duplicateDialog.existing.path, videosPage.crossfade) }
                }
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // ------------------------------------------------------------ Seitenleiste
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: 226
            color: Theme.sidebar

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                anchors.topMargin: 20
                spacing: 4

                RowLayout {
                    Layout.leftMargin: 8
                    Layout.bottomMargin: 22
                    spacing: 10
                    Image {
                        source: "qrc:/afterglide.svg"
                        sourceSize: Qt.size(80, 80)
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 38
                        smooth: true
                    }
                    ColumnLayout {
                        spacing: 0
                        Text { text: "Afterglide"; color: Theme.text; font.pixelSize: 16; font.weight: Font.Bold }
                        Text { text: "Live-Hintergründe"; color: Theme.textDim; font.pixelSize: 12 }
                    }
                }

                NavItem { icon: "home"; text: "Übersicht"; active: win.page === "overview"; onClicked: win.page = "overview" }
                NavItem {
                    icon: "movie"; text: "Videos"; badge: backend.videos.length
                    active: win.page === "videos"; onClicked: win.page = "videos"
                }
                NavItem { icon: "tune"; text: "Verhalten"; active: win.page === "behavior"; onClicked: win.page = "behavior" }
                NavItem { icon: "water"; text: "Live-Wasser"; active: win.page === "water"; onClicked: win.page = "water" }

                Item { Layout.fillHeight: true }

                NavItem {
                    icon: "extension"; text: "Plugin"
                    badge: win.pluginMissing || win.pluginOutdated ? 1 : 0
                    active: win.page === "plugin"; onClicked: win.page = "plugin"
                }
                Text {
                    Layout.leftMargin: 6
                    Layout.topMargin: 14
                    text: "Version " + Qt.application.version
                    color: Theme.textFaint
                    font.pixelSize: 11
                }
            }
        }

        // ------------------------------------------------------------ Inhalt
        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: ["overview", "videos", "behavior", "water", "plugin"].indexOf(win.page)

            // ======================================================== Übersicht
            ScrollView {
                contentWidth: availableWidth
                ColumnLayout {
                    width: parent.width
                    spacing: 16

                    Item { implicitHeight: 12 }

                    // Banner mit laufender Vorschau
                    Rectangle {
                        Layout.leftMargin: 28
                        Layout.rightMargin: 28
                        Layout.fillWidth: true
                        Layout.preferredHeight: 260
                        radius: 14
                        color: Theme.sidebar
                        clip: true

                        LivePreview {
                            anchors.fill: parent
                            video: win.heroVideo
                            speed: win.s.speed || 1
                            deepColor: win.s.deepColor || "#0b4f6c"
                            shallowColor: win.s.shallowColor || "#3fc1c9"
                            waveScale: win.s.waveScale || 1
                            running: win.page === "overview" && win.active
                        }
                        Rectangle {
                            anchors.fill: parent
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: Qt.rgba(0.02, 0.06, 0.07, 0.88) }
                                GradientStop { position: 0.55; color: Qt.rgba(0.02, 0.06, 0.07, 0.35) }
                                GradientStop { position: 1; color: "transparent" }
                            }
                        }
                        ColumnLayout {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 32
                            width: parent.width * 0.55
                            spacing: 8
                            Text { text: "Afterglide"; color: "white"; font.pixelSize: 30; font.weight: Font.Bold }
                            Text {
                                Layout.fillWidth: true
                                text: {
                                    const parts = []
                                    if (backend.desktop.active) parts.push("Desktop")
                                    if (backend.lock.active) parts.push("Sperrbildschirm")
                                    if (parts.length === 0) return "Noch nirgends aktiv. Wähle unten, wo sich der Hintergrund bewegen soll."
                                    return "Aktiv auf: " + parts.join(" und ") + (win.heroVideo ? "  ·  " + win.videoName(win.heroVideo) : "  ·  Live-Wasser")
                                }
                                color: "#d8f3ee"
                                font.pixelSize: 14
                                wrapMode: Text.WordWrap
                            }
                            RowLayout {
                                Layout.topMargin: 10
                                spacing: 10
                                PillButton { text: "Sperrbildschirm testen"; icon: "lock"; style: "light"; onClicked: backend.testLockScreen() }
                                PillButton { text: "Video importieren"; icon: "upload"; style: "glass"; onClicked: { win.page = "videos"; importDialog.open() } }
                            }
                        }
                    }

                    NoticeCard {
                        Layout.leftMargin: 28
                        Layout.rightMargin: 28
                        visible: win.pluginMissing || win.pluginOutdated
                        icon: "extension"
                        tone: Theme.warn
                        toneBg: Theme.warnBg
                        title: win.pluginMissing ? "Plugin nicht installiert" : "Plugin-Update verfügbar"
                        text: win.pluginMissing ? "Ohne das Hintergrund-Plugin kann Plasma nichts abspielen."
                                                : "Installiert ist " + backend.plugin.user + ", mitgeliefert " + backend.plugin.bundled + "."
                        action: win.pluginMissing ? "Installieren" : "Aktualisieren"
                        onActionClicked: backend.installPlugin()
                    }

                    SectionHeader { Layout.leftMargin: 28; Layout.rightMargin: 28; title: "Wo soll sich der Hintergrund bewegen?" }

                    TargetCard {
                        Layout.leftMargin: 28
                        Layout.rightMargin: 28
                        icon: "desktop_windows"
                        title: "Desktop"
                        text: backend.desktop.available
                              ? "Gilt für alle " + backend.desktop.screens + " Bildschirme." + (win.s.stillAfterStart ? " Blendet nach dem Entsperren ins Standbild über." : "")
                              : "Plasma ist gerade nicht erreichbar."
                        current: backend.desktop
                        videos: backend.videos
                        onApply: (mode, video) => backend.applyTarget("desktop", mode, video)
                    }
                    TargetCard {
                        Layout.leftMargin: 28
                        Layout.rightMargin: 28
                        icon: "lock"
                        title: "Sperrbildschirm"
                        text: "Läuft, während der Bildschirm gesperrt ist." + (win.s.promptSlowdown ? " Hält beim Passwort-Dialog als Standbild an." : "")
                        current: backend.lock
                        videos: backend.videos
                        onApply: (mode, video) => backend.applyTarget("lock", mode, video)
                    }

                    // Anmeldebildschirm: braucht Administratorrechte, schreibt /etc/plasmalogin.conf
                    Card {
                        Layout.leftMargin: 28
                        Layout.rightMargin: 28
                        Layout.fillWidth: true
                        implicitHeight: loginCol.implicitHeight + 40
                        ColumnLayout {
                            id: loginCol
                            anchors.fill: parent
                            anchors.margins: 20
                            spacing: 14
                            RowLayout {
                                spacing: 14
                                Rectangle {
                                    implicitWidth: 40; implicitHeight: 40; radius: 10
                                    color: Theme.blueBg
                                    Icon { anchors.centerIn: parent; name: "login"; size: 22; color: Theme.blue }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text { text: "Anmeldebildschirm"; color: Theme.text; font.pixelSize: 16; font.weight: Font.DemiBold }
                                    Text {
                                        Layout.fillWidth: true
                                        text: "Läuft als eigener Systembenutzer. Einrichten stellt Plugin und Video mit Administratorrechten bereit und schaltet den Anmeldebildschirm auf Afterglide um. Die Systemeinstellungen bieten Afterglide nicht zur Auswahl an, dort kannst du nur zurück zu einem Bild wechseln."
                                        color: Theme.textDim; font.pixelSize: 12; wrapMode: Text.WordWrap
                                    }
                                }
                                Tag {
                                    text: backend.plugin.system ? "Plugin " + backend.plugin.system : "Nicht eingerichtet"
                                    check: !!backend.plugin.system
                                    fg: backend.plugin.system ? Theme.blue : Theme.textDim
                                    bg: backend.plugin.system ? Theme.blueBg : Theme.pill
                                }
                            }
                            Text {
                                visible: backend.plugin.loginVideos && backend.plugin.loginVideos.length > 0
                                text: "Bereitgestellte Videos: " + (backend.plugin.loginVideos || []).join(", ")
                                color: Theme.textDim; font.pixelSize: 12
                            }
                            RowLayout {
                                spacing: 10
                                StyledCombo {
                                    id: loginCombo
                                    Layout.fillWidth: true
                                    model: ["Nur Plugin aktualisieren"].concat(backend.videos.map(v => "Video: " + v.name))
                                }
                                PillButton {
                                    text: "Einrichten …"
                                    style: "primary"
                                    enabled: !backend.busy
                                    onClicked: backend.setupLogin(loginCombo.currentIndex > 0 ? backend.videos[loginCombo.currentIndex - 1].path : "")
                                }
                                PillButton { text: "Systemeinstellungen"; onClicked: backend.openLoginSettings() }
                            }
                        }
                    }
                    Item { implicitHeight: 20 }
                }
            }

            // ======================================================== Videos
            ScrollView {
                id: videosPage
                property real crossfade: 3
                contentWidth: availableWidth
                ColumnLayout {
                    width: parent.width
                    spacing: 16
                    Item { implicitHeight: 12 }
                    PageHeader {
                        Layout.leftMargin: 28
                        Layout.rightMargin: 28
                        title: "Videos"
                        subtitle: "Importierte Clips werden zu einer nahtlosen Schleife. Der Ton fällt weg und die Größe passt zu deinem Bildschirm."
                    }

                    // Import
                    Card {
                        Layout.leftMargin: 28
                        Layout.rightMargin: 28
                        Layout.fillWidth: true
                        implicitHeight: importCol.implicitHeight + 40
                        ColumnLayout {
                            id: importCol
                            anchors.fill: parent
                            anchors.margins: 20
                            spacing: 14
                            Text { text: "Neues Video"; color: Theme.text; font.pixelSize: 16; font.weight: Font.DemiBold }
                            RowLayout {
                                visible: !backend.busy
                                spacing: 8
                                Text { text: "Überblenden"; color: Theme.textDim; font.pixelSize: 13; Layout.rightMargin: 4 }
                                Repeater {
                                    model: [2, 3, 5, 8]
                                    PillButton {
                                        required property var modelData
                                        text: modelData + " s"
                                        style: videosPage.crossfade === modelData ? "primary" : "pill"
                                        onClicked: videosPage.crossfade = modelData
                                    }
                                }
                                Text { text: "oder"; color: Theme.textDim; font.pixelSize: 13; Layout.leftMargin: 4; Layout.rightMargin: 4 }
                                PillButton {
                                    text: "Pendel"
                                    style: videosPage.crossfade === 0 ? "primary" : "pill"
                                    onClicked: videosPage.crossfade = 0
                                }
                                Item { Layout.fillWidth: true }
                                PillButton { text: "Ordner öffnen"; onClicked: backend.openLibraryFolder() }
                                PillButton { text: "Video importieren …"; icon: "upload"; style: "primary"; onClicked: importDialog.open() }
                            }
                            ColumnLayout {
                                visible: backend.busy
                                Layout.fillWidth: true
                                spacing: 8
                                RowLayout {
                                    Text { Layout.fillWidth: true; text: backend.busyText; color: Theme.text; font.pixelSize: 13; elide: Text.ElideMiddle }
                                    Text {
                                        visible: backend.progress >= 0
                                        text: Math.round(backend.progress * 100) + " %"
                                        color: Theme.accentBright; font.pixelSize: 13; font.weight: Font.DemiBold
                                    }
                                    PillButton { text: "Abbrechen"; implicitHeight: 28; onClicked: backend.cancelImport() }
                                }
                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: 6
                                    radius: 3
                                    color: Theme.pill
                                    Rectangle {
                                        width: parent.width * Math.max(0, backend.progress)
                                        height: parent.height
                                        radius: 3
                                        color: Theme.accent
                                        Behavior on width { NumberAnimation { duration: 300 } }
                                    }
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                text: videosPage.crossfade > 0
                                      ? "Überblenden: Das Ende blendet weich in den Anfang über. Gut für Wasser, Schnee und Regen. Sehen Anfang und Ende sehr verschieden aus, etwa bei Wolken oder Rauch, sind kurz zwei Bilder übereinander zu sehen. Dann besser Pendel nehmen."
                                      : "Pendel: Der Clip läuft vorwärts und dann rückwärts zurück. Es gibt nie zwei Bilder übereinander, dafür bewegt sich in der zweiten Hälfte alles rückwärts. Gut für Wolken, Rauch und Nebel, weniger für Brandung oder fallenden Schnee."
                                color: Theme.textFaint; font.pixelSize: 12; wrapMode: Text.WordWrap
                            }
                        }
                    }

                    Text {
                        Layout.leftMargin: 28
                        visible: backend.videos.length === 0
                        text: "Noch keine Videos in " + backend.libraryDir
                        color: Theme.textDim; font.pixelSize: 14
                    }

                    GridLayout {
                        id: videoGrid
                        Layout.leftMargin: 28
                        Layout.rightMargin: 28
                        Layout.fillWidth: true
                        columns: Math.max(1, Math.floor((videosPage.availableWidth - 56 + 16) / 356))
                        readonly property real cellWidth: (videosPage.availableWidth - 56 - (columns - 1) * 16) / columns
                        columnSpacing: 16
                        rowSpacing: 16
                        Repeater {
                            model: backend.videos
                            VideoCard {
                                required property var modelData
                                Layout.preferredWidth: videoGrid.cellWidth
                                Layout.alignment: Qt.AlignTop
                                video: modelData
                                usedOnDesktop: backend.desktop.active && backend.desktop.mode === 1 && backend.desktop.video === modelData.path
                                usedOnLock: backend.lock.active && backend.lock.mode === 1 && backend.lock.video === modelData.path
                                onUseFor: target => target === "login" ? backend.setupLogin(modelData.path)
                                                                       : backend.applyTarget(target, 1, modelData.path)
                                onRemove: backend.deleteVideo(modelData.path)
                                busy: backend.busy
                                onReloop: crossfade => backend.reloop(modelData.path, crossfade)
                            }
                        }
                    }
                    Item { implicitHeight: 20 }
                }
            }

            // ======================================================== Verhalten
            ScrollView {
                contentWidth: availableWidth
                ColumnLayout {
                    width: parent.width
                    spacing: 16
                    Item { implicitHeight: 12 }
                    PageHeader {
                        Layout.leftMargin: 28
                        Layout.rightMargin: 28
                        title: "Verhalten"
                        subtitle: "Wie schnell sich der Hintergrund bewegt und wann er zum Standbild wird. Gilt für Desktop und Sperrbildschirm gemeinsam."
                    }
                    Card {
                        Layout.leftMargin: 28
                        Layout.rightMargin: 28
                        Layout.fillWidth: true
                        Layout.maximumWidth: 720
                        implicitHeight: behCol.implicitHeight + 48
                        ColumnLayout {
                            id: behCol
                            anchors.fill: parent
                            anchors.margins: 24
                            spacing: 18
                            StyledSlider {
                                id: speedSlider
                                title: "Tempo"
                                from: 0.2; to: 2; stepSize: 0.05
                                value: win.s.speed || 1
                                suffix: " ×"
                            }
                            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.border }
                            Toggle {
                                id: stillToggle
                                title: "Desktop: nach Anmelden und Entsperren ins Standbild überblenden"
                                text: "Der Hintergrund läuft an der Stelle weiter, an der er auf dem Sperrbildschirm war, und blendet nach gut einer Sekunde weich in ein Standbild über. Spart Strom."
                                checked: !!win.s.stillAfterStart
                            }
                            Toggle {
                                id: promptToggle
                                title: "Sperrbildschirm: beim Passwort-Dialog anhalten"
                                text: "Sobald du tippst oder die Maus bewegst, bleibt der Hintergrund sofort stehen und läuft weiter, wenn der Dialog ausblendet."
                                checked: !!win.s.promptSlowdown
                            }
                            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.border }
                            RowLayout {
                                spacing: 10
                                PillButton {
                                    text: "Speichern"; style: "primary"
                                    onClicked: backend.saveSettings({ speed: speedSlider.value, stillAfterStart: stillToggle.checked, promptSlowdown: promptToggle.checked })
                                }
                                PillButton { text: "Sperrbildschirm testen"; icon: "lock"; onClicked: backend.testLockScreen() }
                            }
                        }
                    }
                    Item { implicitHeight: 20 }
                }
            }

            // ======================================================== Live-Wasser
            ScrollView {
                id: waterPage
                contentWidth: availableWidth
                property color deep: win.s.deepColor || "#0b4f6c"
                property color shallow: win.s.shallowColor || "#3fc1c9"
                Connections {
                    target: backend
                    function onStateChanged() {
                        waterPage.deep = win.s.deepColor
                        waterPage.shallow = win.s.shallowColor
                    }
                }
                ColorDialog { id: colorDialog; property string target; onAccepted: waterPage[target] = selectedColor }

                ColumnLayout {
                    width: parent.width
                    spacing: 16
                    Item { implicitHeight: 12 }
                    PageHeader {
                        Layout.leftMargin: 28
                        Layout.rightMargin: 28
                        title: "Live-Wasser"
                        subtitle: "Ohne Video: Das Wasser wird von deiner Grafikkarte berechnet, mit Lichtmustern am Grund und Sonnenreflexen. Es hat keine sichtbare Schleife."
                    }
                    Rectangle {
                        Layout.leftMargin: 28
                        Layout.rightMargin: 28
                        Layout.fillWidth: true
                        Layout.preferredHeight: 300
                        radius: 14
                        clip: true
                        color: Theme.sidebar
                        LivePreview {
                            anchors.fill: parent
                            deepColor: waterPage.deep
                            shallowColor: waterPage.shallow
                            waveScale: waveSlider.value
                            speed: win.s.speed || 1
                            running: win.page === "water" && win.active
                        }
                    }
                    Card {
                        Layout.leftMargin: 28
                        Layout.rightMargin: 28
                        Layout.fillWidth: true
                        implicitHeight: waterCol.implicitHeight + 48
                        ColumnLayout {
                            id: waterCol
                            anchors.fill: parent
                            anchors.margins: 24
                            spacing: 18
                            RowLayout {
                                spacing: 8
                                Text { text: "Vorlagen"; color: Theme.textDim; font.pixelSize: 13; Layout.rightMargin: 8 }
                                Repeater {
                                    model: [
                                        { name: "Karibik", deep: "#0b4f6c", shallow: "#3fc1c9" },
                                        { name: "Lagune", deep: "#0f6e6a", shallow: "#7fe3c8" },
                                        { name: "Ozean", deep: "#062c4f", shallow: "#1c7fa6" },
                                        { name: "Nacht", deep: "#04121f", shallow: "#164a63" }
                                    ]
                                    PillButton {
                                        required property var modelData
                                        text: modelData.name
                                        onClicked: { waterPage.deep = modelData.deep; waterPage.shallow = modelData.shallow }
                                    }
                                }
                            }
                            RowLayout {
                                spacing: 24
                                Repeater {
                                    model: [{ key: "deep", label: "Tiefes Wasser" }, { key: "shallow", label: "Flaches Wasser" }]
                                    RowLayout {
                                        required property var modelData
                                        spacing: 10
                                        Rectangle {
                                            implicitWidth: 34; implicitHeight: 34; radius: 17
                                            color: waterPage[modelData.key]
                                            border.color: Theme.border; border.width: 2
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    colorDialog.target = modelData.key
                                                    colorDialog.selectedColor = waterPage[modelData.key]
                                                    colorDialog.open()
                                                }
                                            }
                                        }
                                        Text { text: modelData.label; color: Theme.text; font.pixelSize: 13 }
                                    }
                                }
                            }
                            StyledSlider {
                                id: waveSlider
                                Layout.maximumWidth: 520
                                title: "Wellengröße"
                                from: 0.3; to: 3; stepSize: 0.05
                                value: win.s.waveScale || 1
                                suffix: " ×"
                            }
                            PillButton {
                                text: "Speichern"; style: "primary"
                                onClicked: backend.saveSettings({ deepColor: waterPage.deep.toString(), shallowColor: waterPage.shallow.toString(), waveScale: waveSlider.value })
                            }
                        }
                    }
                    Item { implicitHeight: 20 }
                }
            }

            // ======================================================== Plugin
            ScrollView {
                contentWidth: availableWidth
                ColumnLayout {
                    width: parent.width
                    spacing: 16
                    Item { implicitHeight: 12 }
                    PageHeader {
                        Layout.leftMargin: 28
                        Layout.rightMargin: 28
                        title: "Plugin"
                        subtitle: "Das Hintergrund-Plugin „Afterglide“ spielt Videos und Live-Wasser in Plasma ab."
                    }
                    Card {
                        Layout.leftMargin: 28
                        Layout.rightMargin: 28
                        Layout.fillWidth: true
                        Layout.maximumWidth: 720
                        implicitHeight: plugCol.implicitHeight + 48
                        ColumnLayout {
                            id: plugCol
                            anchors.fill: parent
                            anchors.margins: 24
                            spacing: 14
                            Repeater {
                                model: [
                                    { label: "Mitgeliefert", value: backend.plugin.bundled, hint: "" },
                                    { label: "Für dich installiert", value: backend.plugin.user, hint: "Desktop und Sperrbildschirm" },
                                    { label: "Systemweit installiert", value: backend.plugin.system, hint: "Anmeldebildschirm" }
                                ]
                                RowLayout {
                                    required property var modelData
                                    Layout.preferredWidth: plugCol.width
                                    ColumnLayout {
                                        spacing: 0
                                        Text { text: modelData.label; color: Theme.text; font.pixelSize: 14 }
                                        Text { visible: modelData.hint !== ""; text: modelData.hint; color: Theme.textDim; font.pixelSize: 12 }
                                    }
                                    Item { Layout.fillWidth: true }
                                    Tag {
                                        text: modelData.value ? "Version " + modelData.value : "Nicht installiert"
                                        check: !!modelData.value
                                        fg: modelData.value ? Theme.accentBright : Theme.textDim
                                        bg: modelData.value ? Theme.accentBg : Theme.pill
                                    }
                                }
                            }
                            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.border }
                            RowLayout {
                                spacing: 10
                                PillButton {
                                    text: win.pluginMissing ? "Installieren" : "Aktualisieren"
                                    style: "primary"
                                    onClicked: backend.installPlugin()
                                }
                                PillButton {
                                    text: "Für den Anmeldebildschirm installieren …"
                                    enabled: !backend.busy
                                    onClicked: backend.setupLogin("")
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                text: "Nach einem Update übernimmt der Desktop die neue Version erst nach einem Neustart von Plasma oder einer neuen Anmeldung. Der Sperrbildschirm nutzt sie beim nächsten Sperren."
                                color: Theme.textFaint; font.pixelSize: 12; wrapMode: Text.WordWrap
                            }
                        }
                    }
                    Item { implicitHeight: 20 }
                }
            }
        }
    }

    // Laufender Vorgang (Anmeldebildschirm einrichten), wenn nicht auf der Videoseite sichtbar
    Rectangle {
        visible: backend.busy && win.page !== "videos"
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 250
        anchors.bottomMargin: 24
        width: busyRow.implicitWidth + 36
        height: 42
        radius: 21
        color: Theme.card
        border.color: Theme.border
        Row {
            id: busyRow
            anchors.centerIn: parent
            spacing: 10
            BusyIndicator { width: 20; height: 20; running: parent.visible; anchors.verticalCenter: parent.verticalCenter }
            Text {
                text: backend.busyText + (backend.progress > 0 ? "  " + Math.round(backend.progress * 100) + " %" : "")
                color: Theme.text; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    Rectangle {
        id: toast
        property bool error: false
        function show(message, isError) {
            toastText.text = message
            error = isError
            opacity = 1
            toastTimer.restart()
        }
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 24
        width: toastText.implicitWidth + 36
        height: 42
        radius: 21
        color: error ? Theme.dangerBg : Theme.accentBg
        border.color: error ? Theme.danger : Theme.accent
        opacity: 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Text {
            id: toastText
            anchors.centerIn: parent
            color: toast.error ? Theme.danger : Theme.accentBright
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        Timer { id: toastTimer; interval: 3500; onTriggered: toast.opacity = 0 }
    }
}
