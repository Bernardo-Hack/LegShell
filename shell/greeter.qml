import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.components
import qs.panels
import qs.services

// LOGIN screen (greetd), a second entry point next to shell.qml: same folder,
// so it reuses the theme, components and the lock screen's look
// (panels/LockContent.qml). The logic is in services/Greeter.qml; how it's
// installed and started: docs/usage.md, "Login screen (greetd)".
//
// Test inside your session (preview: checks your password, starts nothing):
//   qs -p ~/.config/quickshell/legshell/greeter.qml
ShellRoot {
    Variants {
        model: Quickshell.screens

        OverlayWindow {
            required property var modelData
            screen: modelData

            name: "qs-greeter"
            // Typing goes to the monitor with the mouse (the field is shared anyway)
            WlrLayershell.keyboardFocus: modelData.name === (Hyprland.focusedMonitor?.name ?? Quickshell.screens[0].name)
                ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            LockContent {
                anchors.fill: parent
                auth: Greeter
                greeter: true
                preview: !Greeter.real
            }
        }
    }
}
