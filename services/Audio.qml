pragma Singleton

import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

// Volume of the default audio output and microphone (Pipewire), and the list of
// devices to choose the default from (launcher's Settings section).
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
    readonly property string sinkName: nodeName(sink)

    readonly property real micVolume: source?.audio?.volume ?? 0
    readonly property int micPercent: Math.round(micVolume * 100)
    readonly property string sourceName: nodeName(source)

    function toggleMicMute() {
        if (source?.ready) source.audio.muted = !source.audio.muted;
    }

    function setMicVolume(value: real) {
        if (!source?.ready) return;
        source.audio.muted = false;
        source.audio.volume = Math.round(Math.max(0, Math.min(1, value)) * 100) / 100;
    }

    function changeMicVolume(delta: real) {
        setMicVolume(micVolume + delta);
    }

    // ===== Devices =====
    // Real devices only: "streams" are apps playing/recording (Firefox, Discord...).
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    readonly property var sources: Pipewire.nodes.values.filter(n => n.audio && !n.isSink && !n.isStream)

    function nodeName(node): string {
        return node?.nickname || node?.description || node?.name || "";
    }

    // "preferred" = the default WE ask for; Pipewire then updates defaultAudioSink.
    function setDefaultSink(node) { Pipewire.preferredDefaultAudioSink = node; }
    function setDefaultSource(node) { Pipewire.preferredDefaultAudioSource = node; }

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
    // All devices are tracked so the Settings section can show each one's volume.
    PwObjectTracker {
        objects: [root.sink, root.source, ...root.sinks, ...root.sources].filter(n => n)
    }
}
