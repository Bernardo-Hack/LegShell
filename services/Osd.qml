pragma Singleton

import Quickshell
import QtQuick
import qs.config

// OSD ("on-screen display"): the quick notice that shows up when the volume changes,
// the microphone mutes, Caps Lock turns on...
// It OBSERVES the other services: whether the volume changed via a key,
// pavucontrol or the wheel on the bar, the OSD shows up the same.
Singleton {
    id: root

    property bool visible: false
    property string title: ""    // small line on top (e.g. the audio device); "" = none
    property string icon: ""
    property string label: ""
    property real value: -1      // 0 to 1 = shows a bar; -1 = text only
    property bool highlight: false

    function show(icon: string, label: string, value: real, highlight: bool, title: string) {
        if (!armed) return;
        root.title = title;
        root.icon = icon;
        root.label = label;
        root.value = value;
        root.highlight = highlight;
        visible = true;
        hideTimer.restart();
    }

    Timer {
        id: hideTimer
        interval: 1500
        onTriggered: root.visible = false
    }

    // On startup (and on every hot reload) values go from "empty" to the real
    // value: volume 0 → 50%, Caps Lock false → true... That would look like a change.
    // So we only start showing 1.5s after everything has loaded.
    property bool armed: false
    Timer {
        running: true
        interval: 1500
        onTriggered: root.armed = true
    }

    // ===== Volume =====
    function showVolume() {
        const muted = Audio.muted;
        const p = Audio.percent;
        const icon = muted || p === 0 ? "volume-x" : p < 34 ? "volume" : p < 67 ? "volume-1" : "volume-2";
        show(icon, muted ? I18n.t("Mudo") : `${p}%`, Audio.volume, false, Audio.sinkName);
    }

    // Connections: listens to another object's signals. Every property has a
    // "<name>Changed" signal, and here the handler is "on<Name>Changed".
    Connections {
        target: Audio

        function onPercentChanged() { root.showVolume(); }
        function onMutedChanged() { root.showVolume(); }
        // Switched the output device (launcher, pavucontrol...): show which one
        function onSinkNameChanged() { root.showVolume(); }
        function onMicMutedChanged() {
            root.show(Audio.micMuted ? "mic-off" : "mic",
                      Audio.micMuted ? I18n.t("Microfone mudo") : I18n.t("Microfone ativo"),
                      -1, Audio.micMuted, Audio.sourceName);
        }
    }

    // ===== Keyboard =====
    Connections {
        target: KeyboardLocks

        function onCapsLockChanged() {
            const on = KeyboardLocks.capsLock;
            root.show(on ? "arrow-big-up-dash" : "arrow-big-up",
                      on ? I18n.t("Caps Lock ativado") : I18n.t("Caps Lock desativado"), -1, on, "");
        }
        function onNumLockChanged() {
            const on = KeyboardLocks.numLock;
            root.show("hash", on ? I18n.t("Num Lock ativado") : I18n.t("Num Lock desativado"), -1, on, "");
        }
    }
}
