pragma Singleton

import Quickshell
import QtQuick

// OSD ("on-screen display"): o aviso rápido que aparece quando o volume muda,
// o microfone muta, o Caps Lock liga...
// Ele OBSERVA os outros serviços: não importa se o volume mudou pela tecla,
// pelo pavucontrol ou pela rodinha na barra, o OSD aparece igual.
Singleton {
    id: root

    property bool visible: false
    property string icon: ""
    property string label: ""
    property real value: -1      // 0 a 1 = mostra barra; -1 = só texto
    property bool highlight: false

    function show(icon: string, label: string, value: real, highlight: bool) {
        if (!armed) return;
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

    // Na inicialização (e a cada hot reload) os valores vão de "vazio" pro valor
    // real: volume 0 → 50%, Caps Lock false → true... Isso pareceria uma mudança.
    // Então só começamos a mostrar 1,5s depois de tudo carregar.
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
        show(icon, muted ? "Mudo" : `${p}%`, Audio.volume, false);
    }

    // Connections: escuta sinais de outro objeto. Toda propriedade gera um
    // sinal "<nome>Changed", e aqui o handler é "on<Nome>Changed".
    Connections {
        target: Audio

        function onPercentChanged() { root.showVolume(); }
        function onMutedChanged() { root.showVolume(); }
        function onMicMutedChanged() {
            root.show(Audio.micMuted ? "mic-off" : "mic",
                      Audio.micMuted ? "Microfone mudo" : "Microfone ativo",
                      -1, Audio.micMuted);
        }
    }

    // ===== Teclado =====
    Connections {
        target: KeyboardLocks

        function onCapsLockChanged() {
            const on = KeyboardLocks.capsLock;
            root.show(on ? "arrow-big-up-dash" : "arrow-big-up",
                      on ? "Caps Lock ativado" : "Caps Lock desativado", -1, on);
        }
        function onNumLockChanged() {
            const on = KeyboardLocks.numLock;
            root.show("hash", on ? "Num Lock ativado" : "Num Lock desativado", -1, on);
        }
    }
}
