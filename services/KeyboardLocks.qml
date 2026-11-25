pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Caps Lock and Num Lock state, read from the keyboard LEDs in the kernel:
//   /sys/class/leds/input13::capslock/brightness  →  "1" on, "0" off
// Hyprland doesn't report Caps Lock changes, so we read it every 150ms.
// (It's a tiny kernel file: reading it is practically free.)
Singleton {
    id: root

    property bool capsLock: false
    property bool numLock: false

    // Keyboard LED prefix, e.g. "/sys/class/leds/input13::".
    // The number changes if the keyboard is reconnected, so it's discovered, not hardcoded.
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
        // Keyboard disconnected? Look for it again.
        onLoadFailed: if (!finder.running) finder.running = true
    }

    FileView {
        id: num
        path: root.ledPrefix ? root.ledPrefix + "numlock/brightness" : ""
        printErrors: false
        onLoaded: root.numLock = text().trim() !== "0"
    }
}
