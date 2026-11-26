pragma Singleton

import Quickshell
import QtQuick
import qs.config

Singleton {
    id: root

    // Colors
    // Material 3 style names (the same ones Noctalia uses).
    // Rule: "xText" is the text/icon color to use ON TOP of "x".
    // (It can't be called "onX": in QML, "on" + Uppercase names are signal handlers.)
    //
    // The VALUES come from ColorScheme.qml (palette file, wallpaper via matugen,
    // or a color forced by hand). They're bindings: when the scheme changes,
    // everything using Theme.colors.x repaints by itself.
    readonly property QtObject colors: QtObject {
        readonly property var c: ColorScheme.colors

        readonly property color primary: c.primary
        readonly property color primaryText: c.primaryText
        readonly property color secondary: c.secondary
        readonly property color secondaryText: c.secondaryText
        readonly property color tertiary: c.tertiary
        readonly property color tertiaryText: c.tertiaryText
        readonly property color error: c.error
        readonly property color errorText: c.errorText

        readonly property color surface: c.surface                    // bar / panel background
        readonly property color surfaceText: c.surfaceText            // main text
        readonly property color surfaceVariant: c.surfaceVariant      // background of "pills", buttons
        readonly property color surfaceVariantText: c.surfaceVariantText // secondary text
        readonly property color outline: c.outline                    // borders, separators
        readonly property color shadow: c.shadow
        readonly property color hover: c.hover
        readonly property color hoverText: c.hoverText

        // Background of the bar and panels: "surface" with the transparency
        // chosen in Configurações → Aparência (Preferences.opacity).
        readonly property color panel: Qt.alpha(surface, Preferences.opacity)
    }

    // Fonts
    readonly property QtObject font: QtObject {
        readonly property string family: "Noto Sans Mono"
        readonly property string mono: "FantasqueSansM Nerd Font" // also works for icons
        readonly property QtObject weight: QtObject {
            readonly property int normal: Font.Normal
            readonly property int bold: Font.Bold
        }
        readonly property QtObject size: QtObject {
            readonly property int small: 10
            readonly property int normal: 12
            readonly property int large: 14
            readonly property int icon: 16   // EVEN, same as bar.itemHeight (24): (24-16)/2 = exactly 4px on each side
        }
    }

    // Spacing
    readonly property QtObject spacing: QtObject {
        readonly property int xs: 2
        readonly property int sm: 4
        readonly property int md: 8
        readonly property int lg: 12
        readonly property int xl: 16
    }

    // Corner Radius
    // All follow ONE setting, Preferences.radius (the "lg" value, 12px by
    // default), changed in the launcher's Configurações → Aparência.
    readonly property QtObject radius: QtObject {
        id: radii
        readonly property int lg: Preferences.radius
        readonly property int md: Math.round(lg * 2 / 3)   // 8 at the default
        readonly property int sm: Math.round(lg / 3)       // 4 at the default
        readonly property int full: lg > 0 ? 9999 : 0      // circle (0 = everything square)

        // For "pill" shapes (capsules, buttons, tabs) of a given height:
        // a full pill at the default radius and above, proportionally less
        // round below it, square at 0.
        function pill(height: real): real {
            return height / 2 * Math.min(1, lg / 12);
        }
    }

    // Animation
    readonly property QtObject anim: QtObject {
        readonly property int fast: 120
        readonly property int normal: 200
        readonly property int slow: 350
    }

    // Bar
    readonly property QtObject bar: QtObject {
        readonly property int height: 30
        readonly property int radius: Preferences.radius   // bottom corners of the bar
        readonly property int padding: 8        // distance from the screen edges
        readonly property int itemHeight: 24    // height of capsules and buttons
    }
}
