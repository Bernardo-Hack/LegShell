pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

// Screenshots, done by the shell itself (no Noctalia, no slurp).
//
//   qs ipc call screenshot region   → freezes the screens and lets you choose:
//                                       drag = area   click = window   Enter = whole screen
//   qs ipc call screenshot screen   → the whole focused screen, no questions
//   qs ipc call screenshot cancel   → closes the overlay
//
// The capture is a FROZEN frame (ScreencopyView, panels/ScreenshotOverlay.qml):
// menus and tooltips open when Print was pressed come out in the picture.
//
// What happens with the image:
//   default        opens in swash (annotate, then save/copy from there)
//   Shift held     only copies it to the clipboard
Singleton {
    id: root

    // true while the overlay is up (it's created by panels/ScreenshotOverlay.qml)
    property bool active: false
    // "region" = interactive   "screen" = grab the focused screen right away
    property string mode: "region"

    // Windows on the visible workspaces, for "click = window":
    // [{ x, y, w, h, title, special, floating, focus }] in GLOBAL coordinates,
    // best candidates first (special workspace, then floating, then most recently focused).
    property var windows: []

    // The picture is written here, then handed to swash / wl-copy.
    readonly property string tempFile: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-screenshot.png"

    function start(mode: string) {
        if (active || reader.running) return;
        root.mode = mode;
        reader.running = true;   // windows first, then the overlay
    }

    function cancel() {
        active = false;
    }

    // Reads windows + monitors in one go, so the overlay can tell which windows are visible.
    Process {
        id: reader
        command: ["sh", "-c", "printf '{\"clients\":'; hyprctl clients -j; printf ',\"monitors\":'; hyprctl monitors -j; printf '}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    // Workspaces showing right now (normal + special, per monitor)
                    const visible = new Set();
                    for (const m of data.monitors) {
                        visible.add(m.activeWorkspace.name);
                        if (m.specialWorkspace.name) visible.add(m.specialWorkspace.name);
                    }
                    root.windows = data.clients
                        .filter(c => c.mapped && !c.hidden && visible.has(c.workspace.name))
                        .map(c => ({
                            x: c.at[0], y: c.at[1], w: c.size[0], h: c.size[1],
                            title: c.title,
                            special: c.workspace.name.startsWith("special:"),
                            floating: c.floating,
                            focus: c.focusHistoryID
                        }))
                        // Who's on top where windows overlap (an approximation of the stacking order)
                        .sort((a, b) => (b.special - a.special) || (b.floating - a.floating) || (a.focus - b.focus));
                } catch (e) {
                    root.windows = [];
                }
                root.active = true;
            }
        }
    }

    // Topmost window under a GLOBAL point, or null.
    function windowAt(x: real, y: real): var {
        return windows.find(w => x >= w.x && x < w.x + w.w && y >= w.y && y < w.y + w.h) ?? null;
    }

    // Called by the overlay once the picture is saved to tempFile.
    function deliver(copyOnly: bool) {
        active = false;
        if (copyOnly) {
            // Own scope: wl-copy has to outlive a shell restart to keep holding the image
            Quickshell.execDetached(["systemd-run", "--user", "--scope", "--quiet", "--collect", "--",
                "sh", "-c", 'wl-copy --type image/png < "$1"', "sh", tempFile]);
            Osd.show("clipboard-check", I18n.t("Print copiado"), -1, true, "");
        } else {
            const name = `swash-${Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH:mm:ss")}.png`;
            Quickshell.execDetached(["uwsm", "app", "--",
                "sh", "-c", 'swash --stdin --name "$1" < "$2"', "sh", name, tempFile]);
        }
    }

    IpcHandler {
        target: "screenshot"

        function region(): void { root.start("region"); }
        function screen(): void { root.start("screen"); }
        function cancel(): void { root.cancel(); }
    }
}
