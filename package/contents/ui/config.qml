import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kquickcontrols as KQuickControls

Kirigami.FormLayout {
    id: page

    property alias cfg_Mode: modeBox.currentIndex
    property string cfg_VideoFile
    property alias cfg_StillAfterStart: stillBox.checked
    property alias cfg_PromptSlowdown: promptBox.checked
    property alias cfg_Speed: speedSlider.value
    property alias cfg_WaveScale: scaleSlider.value
    property alias cfg_DeepColor: deepButton.color
    property alias cfg_ShallowColor: shallowButton.color

    QQC2.ComboBox {
        id: modeBox
        Kirigami.FormData.label: i18n("Quelle:")
        model: [i18n("Live-Wasser (Shader)"), i18n("Videodatei")]
    }

    RowLayout {
        Kirigami.FormData.label: i18n("Video:")
        visible: modeBox.currentIndex === 1
        QQC2.TextField {
            Layout.preferredWidth: Kirigami.Units.gridUnit * 18
            text: page.cfg_VideoFile
            placeholderText: i18n("Keine Datei gewählt")
            onTextEdited: page.cfg_VideoFile = text
        }
        QQC2.Button {
            icon.name: "document-open"
            text: i18n("Auswählen…")
            onClicked: fileDialog.open()
        }
    }

    QQC2.CheckBox {
        id: stillBox
        Kirigami.FormData.label: i18n("Verhalten:")
        text: i18n("Nach Anmelden/Entsperren ins Standbild überblenden")
    }
    QQC2.CheckBox {
        id: promptBox
        text: i18n("Auf dem Sperrbildschirm beim Passwort-Dialog ins Standbild überblenden")
    }
    QQC2.Label {
        text: i18n("Wie bei macOS. Nur für den Desktop gedacht, nicht für Sperr- oder Anmeldebildschirm.")
        font: Kirigami.Theme.smallFont
        opacity: 0.7
        wrapMode: Text.WordWrap
        Layout.maximumWidth: Kirigami.Units.gridUnit * 22
    }

    QQC2.Slider {
        id: speedSlider
        Kirigami.FormData.label: i18n("Tempo:")
        from: 0; to: 3; stepSize: 0.05
    }
    QQC2.Slider {
        id: scaleSlider
        Kirigami.FormData.label: i18n("Wellengröße:")
        visible: modeBox.currentIndex === 0
        from: 0.3; to: 3; stepSize: 0.05
    }
    KQuickControls.ColorButton {
        id: deepButton
        Kirigami.FormData.label: i18n("Farbe tiefes Wasser:")
        visible: modeBox.currentIndex === 0
    }
    KQuickControls.ColorButton {
        id: shallowButton
        Kirigami.FormData.label: i18n("Farbe flaches Wasser:")
        visible: modeBox.currentIndex === 0
    }

    FileDialog {
        id: fileDialog
        title: i18n("Video auswählen")
        nameFilters: [i18n("Videos (*.mp4 *.webm *.mkv *.mov)")]
        onAccepted: page.cfg_VideoFile = selectedFile.toString()
    }
}
