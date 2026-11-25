pragma Singleton

import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

// Volume da saída de áudio padrão e mute do microfone (Pipewire).
Singleton {
    id: root

    // A saída padrão (fone, caixa, HDMI...). Muda sozinha se você trocar no pavucontrol.
    readonly property PwNode sink: Pipewire.defaultAudioSink

    readonly property bool ready: sink?.ready ?? false
    readonly property real volume: sink?.audio?.volume ?? 0   // 0.0 a 1.0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property int percent: Math.round(volume * 100)

    // Microfone padrão (entrada)
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool micMuted: source?.audio?.muted ?? false
    readonly property string sinkName: sink?.nickname || sink?.description || ""

    function toggleMicMute() {
        if (source?.ready) source.audio.muted = !source.audio.muted;
    }

    // Limita entre 0 e 100% e arredonda pra não acumular 0.6499999...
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

    // IMPORTANTE: o Pipewire só preenche volume/mute de nós que estão sendo
    // "rastreados". Sem isso, sink.audio fica sem dados.
    PwObjectTracker {
        objects: [root.sink, root.source].filter(n => n)
    }
}
