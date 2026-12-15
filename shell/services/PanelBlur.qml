pragma Singleton

import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.config

// Turns the blur behind the shell's panels on and off (Configurações →
// Aparência → Blur, Preferences.blur).
//
// The blur is Hyprland's, not the shell's: a layer rule in
// hypr/legshell/shell.lua. That rule is kept in the Lua global "legshell_blur",
// so it can be switched live without reloading Hyprland:
//   hyprctl eval 'legshell_blur:set_enabled(false)'
// A config reload makes the rule again (on), so it's set again after each one.
// (How strong the blur is — size, passes — is Hyprland's decoration.blur,
// shared with the windows: ~/.config/hypr/user/decorations.lua.)
Singleton {
    id: root

    readonly property bool enabled: Preferences.blur

    function apply() {
        if (Preferences.greeter) return;   // the login screen has its own compositor config
        // "if": a Hyprland config without LegShell's shell.lua has no such rule
        Quickshell.execDetached(["hyprctl", "eval",
            `if legshell_blur then legshell_blur:set_enabled(${root.enabled}) end`]);
    }

    onEnabledChanged: apply()
    Component.onCompleted: apply()

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded") root.apply();
        }
    }
}
