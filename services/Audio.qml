pragma Singleton

import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

// Volume of the default audio output and microphone mute (Pipewire).
Singleton {
    id: root

    // The default output (headphones, speakers, HDMI...). Follows changes made in pavucontrol.
    readonly property PwNode sink: Pipewire.defaultAudioSink

    readonly property bool ready: sink?.ready ?? false
    readonly property real volume: sink?.audio?.volume ?? 0   // 0.0 to 1.0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property int percent: Math.round(volume * 100)

    // Default microphone (input)
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool micMuted: source?.audio?.muted ?? false
    readonly property string sinkName: sink?.nickname || sink?.description || ""

    function toggleMicMute() {
        if (source?.ready) source.audio.muted = !source.audio.muted;
    }

    // Clamps between 0 and 100% and rounds so 0.6499999... doesn't build up
    function setVolume(value: real) {
        if (!ready) return;
        sink.audio.muted = false;
        sink.audio.volume = Math.round(Math.max(0, Math.min(1, value)) * 100) / 100;
    }

    function changeVolume(delta: real) {
        setVolume(volume + delta);
    }

    function toggleMute() {
        if (ready) sink.audio.muted = !sink.audio.muted;
    }

    // IMPORTANT: Pipewire only fills volume/mute for nodes that are being
    // "tracked". Without this, sink.audio has no data.
    PwObjectTracker {
        objects: [root.sink, root.source].filter(n => n)
    }
}
