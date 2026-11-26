pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Audio spectrum (the bars on the Media page), from cava.
//
// cava listens to what's playing (Pipewire), splits it into frequency bands and
// prints one line per frame: "12;48;100;..." (0-100 per bar, low → high
// frequencies). Config: assets/cava.conf.
//
// It only runs while someone is watching AND something is playing: whoever
// shows the bars adds itself to "viewers" (and removes itself when it goes away).
Singleton {
    id: root

    // How many components are showing the bars right now (0 = cava stopped)
    property int viewers: 0
    readonly property bool wanted: viewers > 0 && Media.isPlaying

    // Bar heights, 0.0 to 1.0
    readonly property int count: 48
    property var bars: new Array(count).fill(0)

    property bool installed: false

    Process {
        running: true
        command: ["sh", "-c", "command -v cava"]
        onExited: code => root.installed = code === 0
    }

    // Checked again when someone starts watching (installed after the shell started)
    onViewersChanged: if (!installed && viewers > 0) checker.running = true
    Process {
        id: checker
        command: ["sh", "-c", "command -v cava"]
        onExited: code => root.installed = code === 0
    }

    Process {
        id: cava
        running: root.wanted && root.installed
        command: ["cava", "-p", Quickshell.shellPath("assets/cava.conf")]
        stdout: SplitParser {
            onRead: line => {
                const values = line.split(";");
                const next = new Array(root.count);
                for (let i = 0; i < root.count; i++) next[i] = (+values[i] || 0) / 100;
                root.bars = next;
            }
        }
        // Stopped (paused / page closed): drop the bars to zero
        onRunningChanged: if (!running) root.bars = new Array(root.count).fill(0)
    }
}
