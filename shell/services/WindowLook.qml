pragma Singleton

import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.config
import qs.theme

// Gives the windows the shell's look, set live in Hyprland with
//   hyprctl eval 'hl.config({ ... })'
// again after each config reload (that puts back the values from
// ~/.config/hypr/user/decorations.lua). Also switches the blur behind the
// shell's own panels (see "Panels' blur" below). Three parts for the windows,
// each switched by a Lua global that LegShell's hyprland.lua sets to true:
//   legshell_window_shadow  decoration.shadow: the same shadow as the panels
//                           (Configurações → Aparência → Sombra: none / soft /
//                           strong, in the theme's shadow color)
//   legshell_window_border  general.col.active_border / inactive_border and
//                           decoration.glow: the theme's primary color on the
//                           focused window, its outline color on the others,
//                           as see-through as the panels' outline
//   legshell_window_rounding decoration.rounding: the panels' corners
//                           (Configurações → Aparência → cantos arredondados)
// A config that only brings the shell in (install.sh --integrate) sets
// neither, so its look stays yours. With the full config, set one to false in
// a file of ~/.config/hypr/user/ to keep your own.
Singleton {
    id: root

    // ===== Shadow =====
    // The numbers follow components/Surface.qml: the reach is where the
    // shell's shadow fades out (1.4 × Theme.surface.shadowBlur), the same
    // offset down, and the darkest pixel (next to the window) as dark as the
    // panels' — with Blur on that is Theme.surface.shadowPeakMax.
    readonly property int shadowRange: Math.round(Theme.surface.shadowBlur * 1.4)
    // Surface's color alpha (a solid surface, nothing behind it), times the
    // ~0.8 its darkest pixel reaches: Hyprland's darkest pixel is the color
    readonly property real shadowPeak: 0.8 * Math.min(Theme.surface.shadowPeakMax / 0.8, 1,
        Theme.surface.shadowOpacity * 1.2)

    readonly property string shadow: Theme.surface.shadow
        ? `{ enabled = true, range = ${shadowRange}, render_power = 3, offset = "0 ${Theme.surface.shadowOffset}", color = "${hyprColor(Theme.colors.shadow, shadowPeak)}" }`
        : `{ enabled = false }`

    // ===== Border =====
    // As see-through as the panels' outline (Theme.surface: thin or bold),
    // so a window's border and the bar's look the same. The glow around the
    // window follows the border, as in decorations.lua
    readonly property string active: hyprColor(Theme.surface.primaryBorder, Theme.surface.primaryBorder.a)
    readonly property string inactive: hyprColor(Theme.surface.outlineBorder, Theme.surface.outlineBorder.a)
    readonly property string border:
        `{ general = { col = { active_border = "${active}", inactive_border = "${inactive}" } }, ` +
        `decoration = { glow = { color = "${active}", color_inactive = "${inactive}" } } }`

    // ===== Corners =====
    // The panels' radius (Theme.radius.lg), drawn as Qt draws a corner: a
    // quarter circle (rounding_power 2; lower is squarer, higher rounder)
    readonly property string rounding: `{ rounding = ${Theme.radius.lg}, rounding_power = 2 }`

    // ===== Panels' blur =====
    // Configurações → Aparência → Blur (Preferences.blur). The blur is
    // Hyprland's: a layer rule in hypr/legshell/shell.lua, kept in the Lua
    // global "legshell_blur", so it can be switched without reloading:
    //   hyprctl eval 'legshell_blur:set_enabled(false)'
    // (How strong it is — size, passes — is Hyprland's decoration.blur, shared
    // with the windows: ~/.config/hypr/user/decorations.lua.)
    readonly property bool blur: Preferences.blur

    // "rgba(rrggbbaa)", as Hyprland takes colors
    function hyprColor(c: color, alpha: real): string {
        const hex = v => Math.round(v * 255).toString(16).padStart(2, "0");
        return `rgba(${hex(c.r)}${hex(c.g)}${hex(c.b)}${hex(alpha)})`;
    }

    // "if": a Hyprland config without the global keeps its own values (and one
    // without LegShell's shell.lua has no blur rule)
    readonly property string lua:
        `if legshell_blur then legshell_blur:set_enabled(${blur}) end ` +
        `if legshell_window_shadow then hl.config({ decoration = { shadow = ${shadow} } }) end ` +
        `if legshell_window_border then hl.config(${border}) end ` +
        `if legshell_window_rounding then hl.config({ decoration = ${rounding} }) end`

    function apply() {
        if (Preferences.greeter) return;   // the login screen has its own compositor config
        Quickshell.execDetached(["hyprctl", "eval", root.lua]);
    }

    // A theme change fades the colors (Theme.colors), so "lua" changes on every
    // frame for a moment: send it once, when it settles
    onLuaChanged: settle.restart()
    Timer {
        id: settle
        interval: 100
        onTriggered: root.apply()
    }
    Component.onCompleted: apply()

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded") root.apply();
        }
    }
}
