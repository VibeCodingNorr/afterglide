import QtQuick
import QtMultimedia
import "."

// Vorschau: spielt ein Video in Schleife oder zeigt das Live-Wasser
Item {
    id: root
    property string video: ""          // lokaler Pfad; leer = Live-Wasser
    property real speed: 1
    property color deepColor: "#0b4f6c"
    property color shallowColor: "#3fc1c9"
    property real waveScale: 1
    property bool running: visible

    clip: true

    ShaderEffect {
        id: water
        anchors.fill: parent
        visible: root.video === "" && backend.shaderUrl !== ""
        property real time: 0
        property vector2d resolution: Qt.vector2d(width, height)
        property color deepColor: root.deepColor
        property color shallowColor: root.shallowColor
        property real waveScale: root.waveScale
        fragmentShader: backend.shaderUrl
    }
    FrameAnimation {
        running: water.visible && root.running
        onTriggered: water.time += frameTime * root.speed
    }

    MediaPlayer {
        id: player
        source: root.video === "" ? "" : "file://" + root.video
        loops: MediaPlayer.Infinite
        playbackRate: Math.max(0.1, root.speed)
        videoOutput: output
        onSourceChanged: if (root.running && source != "") play()
    }
    VideoOutput {
        id: output
        anchors.fill: parent
        visible: root.video !== ""
        fillMode: VideoOutput.PreserveAspectCrop
    }
    onRunningChanged: running && video !== "" ? player.play() : player.pause()
    Component.onCompleted: if (running && video !== "") player.play()
}
