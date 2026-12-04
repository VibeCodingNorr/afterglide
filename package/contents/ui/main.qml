import QtQuick
import QtMultimedia
import org.kde.plasma.plasmoid
import org.kde.plasma.workspace.dbus as DBus
import "."

WallpaperItem {
    id: root

    readonly property real speed: root.configuration.Speed
    readonly property bool settleToStill: root.configuration.StillAfterStart
    readonly property bool useVideo: root.configuration.Mode === 1
                                     && String(root.configuration.VideoFile) !== ""

    // Motion always runs at normal speed. To come to rest, a snapshot of the
    // current frame fades in over the moving picture; once it is fully opaque,
    // playback pauses underneath. To resume, playback starts and the snapshot
    // fades out again. No slow motion.
    property bool frozen: false

    signal resync()

    function freeze() {
        if (frozen || stillFade.to === 1 && stillFade.running)
            return;
        still.scheduleUpdate();
        stillFade.stop();
        stillFade.to = 1;
        stillFade.duration = 1500;
        stillFade.start();
    }

    function unfreeze() {
        settle.stop();
        frozen = false;
        stillFade.stop();
        stillFade.to = 0;
        stillFade.duration = 1000;
        stillFade.start();
    }

    // Start (or restart) in sync with the wall clock, so the lock screen and the
    // desktop show the same moment, then optionally fade to a still image.
    function start() {
        settle.stop();
        stillFade.stop();
        still.opacity = 0;
        frozen = false;
        resync();
        if (settleToStill)
            settle.start();
    }

    function stopNow() {
        settle.stop();
        stillFade.stop();
        still.opacity = 0;
        frozen = true;
    }

    NumberAnimation {
        id: stillFade
        target: still; property: "opacity"
        easing.type: Easing.InOutSine
        onFinished: if (to === 1) root.frozen = true
    }

    // Desktop: after login/unlock, let it run a moment, then fade to a still image.
    SequentialAnimation {
        id: settle
        PauseAnimation { duration: 1200 }
        ScriptAction { script: root.freeze() }
    }

    DBus.SignalWatcher {
        enabled: root.settleToStill
        service: "org.freedesktop.ScreenSaver"
        path: "/ScreenSaver"
        iface: "org.freedesktop.ScreenSaver"
        function dbusActiveChanged(active) {
            active ? root.stopNow() : root.start();
        }
    }

    // Lock screen: stop while the password prompt is shown, and go on when it
    // fades out. The lock screen keeps that state
    // in an item with "uiVisible" and "blockUI"; we look it up in the window.
    property Item lockUi: null

    function findLockUi(item, depth) {
        if (!item || depth > 12)
            return null;
        if (item.uiVisible !== undefined && item.blockUI !== undefined)
            return item;
        const kids = item.children;
        for (let i = 0; i < kids.length; i++) {
            const found = findLockUi(kids[i], depth + 1);
            if (found)
                return found;
        }
        return null;
    }

    Timer {
        id: lockUiSearch
        property int tries: 0
        interval: 500
        repeat: true
        running: !root.settleToStill && root.configuration.PromptSlowdown && !root.lockUi && tries < 20
        onTriggered: {
            tries++;
            const w = root.Window.window;
            if (w)
                root.lockUi = root.findLockUi(w.contentItem, 0);
        }
    }

    // This screen's prompt state, counted into the shared state of all screens:
    // the lock screen shows the prompt on one screen only.
    property bool promptShown: false
    readonly property bool anyPromptShown: Shared.promptCount > 0

    function setPromptShown(shown) {
        if (shown === promptShown)
            return;
        promptShown = shown;
        Shared.promptCount += shown ? 1 : -1;
    }

    Connections {
        target: root.lockUi
        function onUiVisibleChanged() {
            if (root.configuration.PromptSlowdown)
                root.setPromptShown(root.lockUi.uiVisible);
        }
    }

    // Lock screen: stop at once on the current frame and go on at once, no fade.
    onAnyPromptShownChanged: anyPromptShown ? stopNow() : unfreeze()
    Component.onDestruction: setPromptShown(false)

    onSettleToStillChanged: start()
    onUseVideoChanged: start()
    Component.onCompleted: start()

    Item {
        id: content
        anchors.fill: parent

        // Mode 0: real-time water shader.
        ShaderEffect {
            id: water
            anchors.fill: parent
            visible: !root.useVideo

            property real time: 0
            property vector2d resolution: Qt.vector2d(width, height)
            property color deepColor: root.configuration.DeepColor
            property color shallowColor: root.configuration.ShallowColor
            property real waveScale: root.configuration.WaveScale

            fragmentShader: Qt.resolvedUrl("../shaders/water.frag.qsb")

            Connections {
                target: root
                function onResync() {
                    water.time = (Date.now() / 1000 % 86400) * root.speed;
                }
            }
        }

        FrameAnimation {
            running: root.visible && !root.useVideo && !root.frozen
            onTriggered: water.time += frameTime * root.speed
        }

        // Mode 1: looping video file (muted).
        Loader {
            anchors.fill: parent
            active: root.useVideo
            sourceComponent: Item {
                MediaPlayer {
                    id: player
                    source: root.configuration.VideoFile
                    loops: MediaPlayer.Infinite
                    videoOutput: output
                    playbackRate: Math.max(0.1, root.speed)
                    onMediaStatusChanged: {
                        if (mediaStatus === MediaPlayer.LoadedMedia) {
                            syncToClock();
                            update();
                        }
                    }

                    function syncToClock() {
                        if (duration > 0)
                            setPosition(Math.floor((Date.now() * root.speed) % duration));
                    }

                    function update() {
                        if (root.visible && !root.frozen) play(); else pause();
                    }
                }

                VideoOutput {
                    id: output
                    anchors.fill: parent
                    fillMode: VideoOutput.PreserveAspectCrop
                }

                Connections {
                    target: root
                    function onResync() { player.syncToClock(); player.update(); }
                    function onFrozenChanged() { player.update(); }
                    function onVisibleChanged() { player.update(); }
                }
            }
        }
    }

    // Snapshot of the moving picture, captured on freeze() and faded in on top.
    ShaderEffectSource {
        id: still
        anchors.fill: parent
        sourceItem: content
        live: false
        hideSource: false
        opacity: 0
        visible: opacity > 0
    }
}
