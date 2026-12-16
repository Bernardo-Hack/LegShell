pragma Singleton

import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import qs.config

// The "place a panel by hand" mode (Configurações → Painéis → Notificações/OSD/Launcher):
// panels/PlacementEditor.qml draws a preview of the panel over the focused
// monitor, to drag or type x/y into; saving stores it in Preferences
// (setCustomPosition) and switches the panel to "custom".
Singleton {
    id: root

    // Panel being placed: "notifications" | "osd" | "launcher" ("" = editor closed)
    property string panel: ""
    readonly property bool active: panel !== ""
    // Monitor the editor opened on (fixed while it's open)
    property string screenName: ""

    readonly property var panels: Preferences.placeable
    // Opened from the launcher (Configurações): it comes back when done
    property bool fromLauncher: false

    function edit(name: string): bool {
        if (!panels.includes(name)) return false;
        screenName = Hyprland.focusedMonitor?.name ?? "";
        fromLauncher = Launcher.open;
        panel = name;
        Launcher.close();
        return true;
    }

    // place: "custom" (at x, y) or a preset the editor recognized ("center"
    // when it was left centered, "top"...). w/h: the launcher's size; list: how
    // much of its width the list takes, in %.
    function save(x: real, y: real, w: real, h: real, list: int, place: string) {
        if (!active) return;
        if (panel === "launcher") Preferences.setLauncherSize(w, h, list);
        if (place === "custom") Preferences.setCustomPosition(panel, x, y);
        else Preferences.setPosition(panel, place);
        finish();
    }

    function cancel() { finish(); }

    function finish() {
        panel = "";
        if (fromLauncher) Launcher.showSection("settings");
        fromLauncher = false;
    }

    // qs -c legshell ipc call placement edit notifications | edit osd | edit launcher | cancel
    IpcHandler {
        target: "placement"

        function edit(panel: string): string {
            if (!root.edit(panel)) return `unknown panel "${panel}". Valid: ${root.panels.join(", ")}`;
            return "ok";
        }
        function cancel(): void { root.cancel(); }
    }
}
