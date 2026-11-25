pragma Singleton

import Quickshell
import QtQuick

// Session actions (lock, log out, power off...) and the menu state.
// Anything can open the menu: bar button, keybind (via IPC), etc.
Singleton {
    id: root

    property bool menuOpen: false

    function openMenu() { menuOpen = true; }
    function closeMenu() { menuOpen = false; }
    function toggleMenu() { menuOpen = !menuOpen; }

    // Same actions and countdowns as in Noctalia.
    //   countdown: seconds to wait before running (0 = immediately)
    //   destructive: shown in red
    readonly property var actions: [
        {
            label: "Bloquear", icon: "lock", countdown: 0,
            // TEMPORARY: uses Noctalia's lock screen until we have our own (Phase 5)
            command: ["noctalia", "msg", "session", "lock"]
        },
        {
            label: "Sair", icon: "log-out", countdown: 0,
            // Ends the session through systemd-logind (doesn't depend on the Hyprland config format)
            command: ["sh", "-c", "loginctl terminate-session \"$XDG_SESSION_ID\""]
        },
        {
            label: "Suspender", icon: "moon", countdown: 3,
            // Lock first, so nobody finds the session open when it wakes up
            command: ["sh", "-c", "noctalia msg session lock; sleep 1; systemctl suspend"]
        },
        {
            label: "Reiniciar", icon: "rotate-ccw", countdown: 3,
            command: ["systemctl", "reboot"]
        },
        {
            label: "Desligar", icon: "power", countdown: 3, destructive: true,
            command: ["systemctl", "poweroff"]
        }
    ]

    function run(action) {
        closeMenu();
        Quickshell.execDetached(action.command);
    }
}
