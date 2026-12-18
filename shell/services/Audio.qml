pragma Singleton

import Quickshell
import Quickshell.Io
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
    readonly property string sourceName: nodeName(source)

    function toggleMicMute() {
        if (source?.ready) toggleNodeMute(source);
    }

    function setMicVolume(value: real) {
        if (source?.ready) setNodeVolume(source, value);
    }

    function changeMicVolume(delta: real) {
        setMicVolume(micVolume + delta);
    }

    // ===== Devices =====
    // Real devices only: "streams" are apps playing/recording (Firefox, Discord...).
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    readonly property var sources: Pipewire.nodes.values.filter(n => n.audio && !n.isSink && !n.isStream)

    // What the Áudio page lists: without the ones with nothing plugged in (a
    // laptop's HDMI outputs and headset mic exist even with no cable), unless
    // it's the one in use. The IPC keeps listing all of them.
    readonly property var shownSinks: sinks.filter(n => n === sink || !AudioCards.unplugged.includes(n.name))
    readonly property var shownSources: sources.filter(n => n === source || !AudioCards.unplugged.includes(n.name))

    // Apps playing sound right now (Spotify, Firefox, Discord...): PipeWire's
    // "Stream/Output/Audio" nodes, which Quickshell flags as stream + sink.
    // Each has its own volume, on top of the output's.
    // (type & 1 = PwNodeType's Audio flag: "n.audio" only exists once tracked)
    readonly property var apps: Pipewire.nodes.values.filter(n => (n.type & 1) && n.isStream && n.isSink)

    function nodeName(node): string {
        return node?.nickname || node?.description || node?.name || "";
    }

    // "Spotify" (and what it's playing, when it says: "Firefox · YouTube")
    function appName(node): string {
        const p = node?.properties ?? {};
        return p["application.name"] || p["application.process.binary"] || nodeName(node);
    }
    function appMedia(node): string {
        const p = node?.properties ?? {};
        const media = p["media.name"] ?? "";
        // Many players just say "Playback" / "audio stream": not worth showing
        return /^(playback|audio stream|output|reprodução)$/i.test(media) || media === appName(node) ? "" : media;
    }

    // "preferred" = the default WE ask for; Pipewire then updates defaultAudioSink.
    function setDefaultSink(node) { Pipewire.preferredDefaultAudioSink = node; }
    function setDefaultSource(node) { Pipewire.preferredDefaultAudioSource = node; }

    function setVolume(value: real) {
        if (ready) setNodeVolume(sink, value);
    }

    function changeVolume(delta: real) {
        setVolume(volume + delta);
    }

    function toggleMute() {
        if (ready) toggleNodeMute(sink);
    }

    // Any node's volume (a device, or an app in Audio.apps): unmutes it too.
    // Clamps between 0 and 100% and rounds so 0.6499999... doesn't build up
    function setNodeVolume(node, value: real) {
        const audio = node?.audio;
        if (!audio) return;
        audio.muted = false;
        audio.volume = Math.round(Math.max(0, Math.min(1, value)) * 100) / 100;
    }
    function toggleNodeMute(node) {
        if (node?.audio) node.audio.muted = !node.audio.muted;
    }

    // IMPORTANT: Pipewire only fills volume/mute for nodes that are being
    // "tracked". Without this, sink.audio has no data.
    // All devices are tracked so the Settings section can show each one's volume.
    PwObjectTracker {
        objects: [root.sink, root.source, ...root.sinks, ...root.sources, ...root.apps].filter(n => n)
    }

    // ===== IPC =====
    // Volume keys step (the launcher's Hardware page uses the same 5%)
    readonly property real step: 0.05

    function percentText(value: real, isMuted: bool): string {
        return `${Math.round(value * 100)}%${isMuted ? " (muted)" : ""}`;
    }

    // A device by its name (nickname / description / node name, any case,
    // partial match ok) or by its Pipewire id.
    function findNode(list, query: string): var {
        const q = query.toLowerCase();
        return list.find(n => `${n.id}` === query)
            ?? list.find(n => [n.nickname, n.description, n.name].some(t => (t ?? "").toLowerCase() === q))
            ?? list.find(n => [n.nickname, n.description, n.name].some(t => (t ?? "").toLowerCase().includes(q)))
            ?? null;
    }

    // "* 76  ECHO NANO" lines, the default one marked
    function listNodes(list, current): string {
        return list.map(n => `${n === current ? "*" : " "} ${n.id}\t${nodeName(n)}`).join("\n");
    }

    // qs -c legshell ipc call volume set 40 | up | down | toggleMute | get   (default output)
    IpcHandler {
        target: "volume"

        function set(percent: int): string {
            if (percent < 0 || percent > 100) return "volume must be 0–100 %";
            if (!root.ready) return "no audio output";
            root.setVolume(percent / 100);
            return "ok";
        }
        function up(): void { root.changeVolume(root.step); }
        function down(): void { root.changeVolume(-root.step); }
        function toggleMute(): void { root.toggleMute(); }
        function get(): string { return `${root.percentText(root.volume, root.muted)} · ${root.sinkName}`; }
    }

    // qs -c legshell ipc call mic set 80 | up | down | toggleMute | get   (default input)
    IpcHandler {
        target: "mic"

        function set(percent: int): string {
            if (percent < 0 || percent > 100) return "volume must be 0–100 %";
            if (!root.source?.ready) return "no audio input";
            root.setMicVolume(percent / 100);
            return "ok";
        }
        function up(): void { root.changeMicVolume(root.step); }
        function down(): void { root.changeMicVolume(-root.step); }
        function toggleMute(): void { root.toggleMicMute(); }
        function get(): string { return `${root.percentText(root.micVolume, root.micMuted)} · ${root.sourceName}`; }
    }

    // qs -c legshell ipc call audio listOutputs | setOutput "<name or id>" | listInputs | setInput ... | get
    IpcHandler {
        target: "audio"

        function listOutputs(): string { return root.listNodes(root.sinks, root.sink); }
        function listInputs(): string { return root.listNodes(root.sources, root.source); }

        function setOutput(device: string): string {
            const node = root.findNode(root.sinks, device);
            if (!node) return `output "${device}" not found. Available:\n${root.listNodes(root.sinks, root.sink)}`;
            root.setDefaultSink(node);
            return "ok";
        }
        function setInput(device: string): string {
            const node = root.findNode(root.sources, device);
            if (!node) return `input "${device}" not found. Available:\n${root.listNodes(root.sources, root.source)}`;
            root.setDefaultSource(node);
            return "ok";
        }

        function get(): string {
            return `output: ${root.sinkName} · ${root.percentText(root.volume, root.muted)}\n`
                 + `input: ${root.sourceName} · ${root.percentText(root.micVolume, root.micMuted)}`;
        }
    }
}
