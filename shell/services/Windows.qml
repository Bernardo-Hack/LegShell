pragma Singleton

import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

// Window switcher state (Super+Tab), shown by panels/WindowSwitcher.qml.
//
//   Super+Tab      opens it with the PREVIOUS window selected; while Super is held,
//                  each Tab moves on (Shift+Tab goes back — Hyprland calls next()/previous())
//   release Super  focuses the selected window (also Enter / click; Esc cancels)
//
// Windows come from "hyprctl clients -j", in focus order (most recent first),
// from every workspace, special ones included.
Singleton {
    id: root

    property bool open: false
    property int selected: 0

    // [{ address, title, appId, workspace, special }]
    property var windows: []

    // Mouse position (global coordinates) when it opened: the circle's center
    property point cursor: Qt.point(0, 0)

    property int pendingStep: 1   // which way the first press goes

    function next() { step(1); }
    function previous() { step(-1); }

    function step(dir: int) {
        if (!open) {
            pendingStep = dir;
            if (!reader.running) reader.running = true;
            return;
        }
        const n = windows.length;
        if (n > 0) selected = (selected + dir + n) % n;
    }

    function confirm() {
        const w = windows[selected];
        open = false;
        if (!w || !/^0x[0-9a-f]+$/.test(w.address)) return;
        focusTarget = w.address;
        // Wait for the switcher's own window to go away first: when a layer with
        // the keyboard closes, Hyprland gives the focus back to the previous
        // window — which would undo a focus requested at the same moment.
        focusLater.restart();
    }

    property string focusTarget: ""
    Timer {
        id: focusLater
        interval: 120
        // Hyprland's own "focus this window" (also switches to its workspace).
        // (A Wayland "activate" request would be ignored: Hyprland only honours
        // those with misc.focus_on_activate, which lets any app steal focus.)
        // With the Lua config, "dispatch" takes a Lua dispatcher expression.
        onTriggered: Hyprland.dispatch(`hl.dsp.focus({ window = "address:${root.focusTarget}" })`)
    }

    function cancel() {
        open = false;
    }

    Process {
        id: reader
        // Windows + the mouse position, in one JSON
        command: ["sh", "-c", "printf '{\"clients\":'; hyprctl clients -j; printf ',\"cursor\":'; hyprctl cursorpos -j; printf '}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                let clients = [];
                try {
                    const data = JSON.parse(text);
                    clients = data.clients;
                    root.cursor = Qt.point(data.cursor.x, data.cursor.y);
                } catch (e) {
                    return;
                }
                root.windows = clients
                    .filter(c => c.mapped && !c.hidden)
                    .sort((a, b) => a.focusHistoryID - b.focusHistoryID)   // 0 = the focused one
                    .map(c => ({
                        address: c.address,
                        title: c.title,
                        appId: c.class,
                        workspace: c.workspace.name.replace(/^special:/, ""),
                        special: c.workspace.name.startsWith("special:")
                    }));
                if (root.windows.length === 0) return;
                // Starts on the previous window (index 1): one Super+Tab = "go back"
                const n = root.windows.length;
                root.selected = n > 1 ? (root.pendingStep > 0 ? 1 : n - 1) : 0;
                root.open = true;
            }
        }
    }

    // qs -c legshell ipc call windows next | previous | confirm | close
    IpcHandler {
        target: "windows"

        function next(): void { root.next(); }
        function previous(): void { root.previous(); }
        function confirm(): void { root.confirm(); }
        function close(): void { root.cancel(); }
    }
}
