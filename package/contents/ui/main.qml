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

    // 1 = full speed, 0 = frozen.
    property real motion: 1

    signal resync()

    // Start (or restart) in sync with the wall clock, so the lock screen and the
    // desktop show the same moment, then optionally slow to a stop.
    function start() {
        settle.stop();
        motion = 1;
        resync();
        if (settleToStill)
            settle.start();
    }

    function stop() {
        settle.stop();
        motion = 0;
    }

    // Desktop: after login/unlock, glide to a still image.
    SequentialAnimation {
        id: settle
        PauseAnimation { duration: 200 }
        NumberAnimation {
            target: root; property: "motion"; to: 0
            duration: 3500; easing.type: Easing.OutQuad
        }
    }

    DBus.SignalWatcher {
        enabled: root.settleToStill
        service: "org.freedesktop.ScreenSaver"
        path: "/ScreenSaver"
        iface: "org.freedesktop.ScreenSaver"
        function dbusActiveChanged(active) {
            active ? root.stop() : root.start();
        }
    }

    // Lock screen: glide to a stop while the password prompt is shown, and
    // pick up speed again when it fades out. The lock screen keeps that state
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

    // This screen's prompt state, counted into the shared state of all screens.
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

    onAnyPromptShownChanged: {
        promptGlide.stop();
        promptGlide.to = anyPromptShown ? 0 : 1;
        promptGlide.duration = anyPromptShown ? 3000 : 2200;
        promptGlide.start();
    }

    Component.onDestruction: setPromptShown(false)

    NumberAnimation {
        id: promptGlide
        target: root; property: "motion"
        easing.type: Easing.InOutSine
    }

    onSettleToStillChanged: start()
    onUseVideoChanged: start()
    Component.onCompleted: start()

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
        running: root.visible && !root.useVideo && root.motion > 0
        onTriggered: water.time += frameTime * root.speed * root.motion
    }

    // Mode 1: looping video file (muted), with temporal smoothing at low speed.
    Loader {
        anchors.fill: parent
        active: root.useVideo
        sourceComponent: Item {
            id: videoRoot

            readonly property real rate: Math.max(0.05, Math.round(root.speed * root.motion * 100) / 100)
            // Render the smoothing chain only while moving, plus a moment to settle.
            readonly property bool rendering: root.visible && (root.motion > 0 || freezeTimer.running)

            Timer { id: freezeTimer; interval: 3000 }

            MediaPlayer {
                id: player
                source: root.configuration.VideoFile
                loops: MediaPlayer.Infinite
                videoOutput: output
                playbackRate: videoRoot.rate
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
                    if (root.visible && root.motion > 0) play(); else pause();
                }
            }

            VideoOutput {
                id: output
                anchors.fill: parent
                fillMode: VideoOutput.PreserveAspectCrop
            }

            ShaderEffectSource {
                id: currentFrame
                sourceItem: output
                hideSource: true
                live: videoRoot.rendering
            }

            // Output = mix(previous output, new frame, k). At full speed k = 1
            // (plain video); the slower it plays, the softer frames fade into each other.
            ShaderEffect {
                id: blend
                anchors.fill: parent
                property variant current: currentFrame
                property variant previous: previousFrame
                property real k: 1
                fragmentShader: Qt.resolvedUrl("../shaders/blend.frag.qsb")
            }

            ShaderEffectSource {
                id: previousFrame
                sourceItem: blend
                recursive: true
                live: videoRoot.rendering
                format: ShaderEffectSource.RGBA16F
            }

            FrameAnimation {
                running: videoRoot.rendering
                onTriggered: {
                    // Video frame interval at current speed, ~33 ms at 1x.
                    const r = root.speed * root.motion;
                    const tau = r >= 0.95 ? 0 : (1 / 30) * (1 / Math.max(r, 0.05) - 0.9);
                    blend.k = tau <= 0 ? 1 : 1 - Math.exp(-frameTime / tau);
                }
            }

            Connections {
                target: root
                function onResync() { player.syncToClock(); player.update(); }
                function onMotionChanged() {
                    player.update();
                    if (root.motion <= 0) freezeTimer.restart();
                }
                function onVisibleChanged() { player.update(); }
            }
        }
    }
}
