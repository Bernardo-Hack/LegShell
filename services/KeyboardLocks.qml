pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Estado do Caps Lock e Num Lock, lido dos LEDs do teclado no kernel:
//   /sys/class/leds/input13::capslock/brightness  →  "1" ligado, "0" desligado
// O Hyprland não avisa quando o Caps Lock muda, então lemos a cada 150ms.
// (É um arquivo minúsculo do kernel: ler é praticamente de graça.)
Singleton {
    id: root

    property bool capsLock: false
    property bool numLock: false

    // Prefixo dos LEDs do teclado, ex.: "/sys/class/leds/input13::".
    // O número muda se o teclado for reconectado, por isso é descoberto, não fixo.
    property string ledPrefix: ""

    Process {
        id: finder
        running: true
        command: ["sh", "-c", "ls -d /sys/class/leds/*::capslock 2>/dev/null | head -n1"]
        stdout: StdioCollector {
            onStreamFinished: root.ledPrefix = text.trim().replace(/capslock$/, "")
        }
    }

    Timer {
        interval: 150
        repeat: true
        running: root.ledPrefix !== ""
        onTriggered: {
            caps.reload();
            num.reload();
        }
    }

    FileView {
        id: caps
        path: root.ledPrefix ? root.ledPrefix + "capslock/brightness" : ""
        printErrors: false
        onLoaded: root.capsLock = text().trim() !== "0"
        // Teclado desconectado? Procura de novo.
        onLoadFailed: if (!finder.running) finder.running = true
    }

    FileView {
        id: num
        path: root.ledPrefix ? root.ledPrefix + "numlock/brightness" : ""
        printErrors: false
        onLoaded: root.numLock = text().trim() !== "0"
    }
}
