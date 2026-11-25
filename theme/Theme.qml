pragma Singleton

import Quickshell
import QtQuick

Singleton {
    id: root

    // Colors
    // Material 3 style names (the same ones Noctalia uses).
    // Rule: "xText" is the text/icon color to use ON TOP of "x".
    // (It can't be called "onX": in QML, "on" + Uppercase names are signal handlers.)
    readonly property QtObject colors: QtObject {
        readonly property color primary: "#98a0b3"
        readonly property color primaryText: "#1c1d22"
        readonly property color secondary: "#8d8ea5"
        readonly property color secondaryText: "#1c1d22"
        readonly property color tertiary: "#938fa3"
        readonly property color tertiaryText: "#1c1d22"
        readonly property color error: "#fd4663"
        readonly property color errorText: "#1c1d22"

        readonly property color surface: "#1c1e21"          // bar / panel background
        readonly property color surfaceText: "#f2f2f3"        // main text
        readonly property color surfaceVariant: "#2f3137"   // background of "pills", buttons
        readonly property color surfaceVariantText: "#b0b2b5" // secondary text
        readonly property color outline: "#656970"          // borders, separators
        readonly property color shadow: "#1c1e21"
        readonly property color hover: "#938fa3"
        readonly property color hoverText: "#1c1d22"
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
    readonly property QtObject radius: QtObject {
        readonly property int sm: 4
        readonly property int md: 8
        readonly property int lg: 12
        readonly property int full: 9999 // pill / circle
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
        readonly property int radius: 12        // bottom corners of the bar
        readonly property int padding: 8        // distance from the screen edges
        readonly property int itemHeight: 24    // height of capsules and buttons
    }
}
