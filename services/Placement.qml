pragma Singleton

import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import qs.config

// The "place a panel by hand" mode (Configurações → Posição → Personalizado…):
// panels/PlacementEditor.qml draws a preview of the panel over the focused
// monitor, to drag or type x/y into; saving stores it in Preferences
// (setCustomPosition) and switches the panel to "custom".
Singleton {
    id: root

    // Panel being placed: "notifications" | "osd" ("" = editor closed)
    property string panel: ""
    readonly property bool active: panel !== ""
    // Monitor the editor opened on (fixed while it's open)
    property string screenName: ""

    readonly property var panels: ["notifications", "osd"]

    function edit(name: string): bool {
        if (!panels.includes(name)) return false;
        screenName = Hyprland.focusedMonitor?.name ?? "";
        panel = name;
        Launcher.close();
        return true;
    }

    function save(x: real, y: real) {
        if (active) Preferences.setCustomPosition(panel, x, y);
        panel = "";
    }

    function cancel() {
        panel = "";
    }

    // qs ipc call placement edit notifications | edit osd | cancel
    IpcHandler {
        target: "placement"

        function edit(panel: string): string {
            if (!root.edit(panel)) return `unknown panel "${panel}". Valid: ${root.panels.join(", ")}`;
            return "ok";
        }
        function cancel(): void { root.cancel(); }
    }
}
