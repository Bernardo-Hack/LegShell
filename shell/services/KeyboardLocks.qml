pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

// Caps Lock and Num Lock state, read from the keyboard LEDs in the kernel:
//   /sys/class/leds/input13::capslock/brightness  →  "1" on, "0" off
//
// Hyprland doesn't report lock changes, but it can run a command when the key
// is pressed without taking it from the apps (binds.lua: Caps_Lock / Num_Lock
// with non_consuming → `qs -c legshell ipc call keyboard refresh`). So the LEDs are read
// right after a press, plus every 2 s just in case (another keyboard, a
// missing bind). Reading them every 150 ms instead cost ~14 wakeups/s.
// The login screen has no such binds: it keeps the fast reading.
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

    function read() {
        caps.reload();
        num.reload();
    }

    // Safety net, every 2 s on the shell's clock tick (the keys themselves are
    // read right away: binds.lua → qs -c legshell ipc call keyboard refresh)
    Connections {
        target: Time
        enabled: !Preferences.greeter && root.ledPrefix !== ""
        function onDateChanged() {
            if (Time.date.getSeconds() % 2 === 0) root.read();
        }
    }
    // The login screen has no such binds: polling is its only source
    Timer {
        interval: 150
        repeat: true
        running: Preferences.greeter && root.ledPrefix !== ""
        onTriggered: root.read()
    }

    // After a press: the kernel turns the LED on/off a moment later, so read a
    // few times over the next ~half second
    Timer {
        id: burst
        property int left: 0
        interval: 60
        repeat: true
        onTriggered: {
            root.read();
            if (--left <= 0) stop();
        }
    }

    // qs -c legshell ipc call keyboard refresh   (bound to Caps_Lock / Num_Lock in binds.lua)
    IpcHandler {
        target: "keyboard"

        function refresh(): void {
            if (root.ledPrefix === "") return;
            burst.left = 6;
            burst.restart();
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
