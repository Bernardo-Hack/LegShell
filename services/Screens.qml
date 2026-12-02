pragma Singleton

import Quickshell
import Quickshell.Hyprland
import QtQuick

// The monitor with the focus (where the launcher, the session menu, the OSD...
// open). One place for what each panel used to work out by itself.
Singleton {
    // The screen of Hyprland's focused monitor (the first one, if unknown)
    readonly property var focused: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0] ?? null
}
