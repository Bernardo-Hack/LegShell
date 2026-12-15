pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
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
        readonly property string family: Preferences.fontFamily   // Configurações → Fonte
        readonly property string mono: "FantasqueSansM Nerd Font" // also works for icons
        readonly property QtObject weight: QtObject {
            readonly property int normal: Font.Normal
            readonly property int bold: Font.Bold
        }
        readonly property QtObject size: QtObject {
            // Configurações → Fonte → Tamanho (Preferences.fontSize, default 12)
            readonly property int normal: Preferences.fontSize
            readonly property int small: normal - 2
            readonly property int large: normal + 2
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
    // Durations here; the speed CURVE comes from Hyprland (below), so the shell
    // moves with the same feel as the windows. Use components/Anim.qml and
    // ColorAnim.qml, which already apply both.
    readonly property QtObject anim: QtObject {
        readonly property int fast: 120
        readonly property int normal: 200
        readonly property int slow: 350

        // Panels opening (components/PanelEnter.qml): fade in while growing from
        // enterScale to full size, in enter ms.
        readonly property real enterScale: 0.97
        readonly property int enter: normal
        // Panels closing: the window just goes away and Hyprland's layer animation
        // fades it out. This is how long that takes ("global" speed × 100 ms), for
        // the few exits drawn by the shell itself (a notification card while
        // others stay on screen).
        readonly property int exit: root.motion.duration ?? 300

        // Cubic Bézier, in QML's format: [x1, y1, x2, y2, 1, 1]
        readonly property var curve: root.motion.curve
        readonly property string curveName: root.motion.name
    }

    // ===== Curve from Hyprland =====
    // Asks Hyprland (hyprctl animations -j) which bezier curve the "global"
    // animation uses, and its points. A Hyprland bezier is two control points
    // between (0,0) and (1,1) — exactly what QML's Easing.BezierSpline takes,
    // so it's the same curve. Spring curves have no exact QML equivalent: the
    // bezier is used. Asked again whenever Hyprland reloads its config: change
    // the curve (~/.config/hypr/user/animations.lua) and the shell follows.

    // Used until Hyprland answers, or if it can't (a gentle ease-out)
    readonly property var fallbackMotion: ({ name: "fallback", curve: [0.25, 1, 0.5, 1, 1, 1], duration: 300 })
    property var motion: fallbackMotion

    Process {
        id: animationsQuery
        running: true
        command: ["hyprctl", "-j", "animations"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.motion = root.parseMotion(text);
                console.info(`Theme: animation curve "${root.motion.name}" [${root.motion.curve.slice(0, 4).join(", ")}], ${root.motion.duration} ms`);
            }
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded") animationsQuery.running = true;
        }
    }

    // hyprctl -j animations → [[animations], [curves]]
    function parseMotion(text: string): var {
        try {
            const [animations, curves] = JSON.parse(text);
            const global = animations.find(a => a.name === "global");
            const curve = curves.find(c => c.name === global?.bezier);
            // Hyprland counts in 100 ms steps (speed = 3 → 300 ms)
            const duration = global?.speed > 0 ? Math.round(global.speed * 100) : 300;
            if (curve) return { name: curve.name, curve: [curve.X0, curve.Y0, curve.X1, curve.Y1, 1, 1], duration };
            console.warn(`Theme: Hyprland's "global" animation has no bezier curve; using the fallback`);
        } catch (e) {
            console.warn("Theme: couldn't read hyprctl animations:", e);
        }
        return fallbackMotion;
    }

    // Panel sizes and margins, shared with the placement editor (it draws
    // stand-ins of these panels: they must match, or saved places drift)
    readonly property QtObject panels: QtObject {
        readonly property int notificationWidth: 360
        readonly property int notificationMarginX: 20   // from the screen's side
        readonly property int notificationMarginY: 8    // from the bar / the edge
        readonly property int osdMargin: 96             // from the top / bottom edge
        readonly property int osdHeight: 48             // the pill (without a title)
        readonly property int osdBarWidth: 160          // the level bar
        readonly property int osdLabelWidth: 44         // "50%"
        readonly property int launcherTopOffset: 48     // "top": this far below the bar
    }

    // Bar
    readonly property QtObject bar: QtObject {
        readonly property int height: itemHeight + 6
        readonly property int radius: Preferences.radius   // bottom corners of the bar
        readonly property int padding: 8        // distance from the screen edges
        // Height of capsules and buttons: 24, more when the text is bigger (always
        // even, so the 16px icons sit exactly in the middle)
        readonly property int itemHeight: Math.max(24, 2 * Math.ceil((root.font.size.normal + 12) / 2))
        // A merged bar (widgets + the dock's apps) is thicker: its apps' icons are
        // the dock's size (Preferences.dockSize), with room around them
        readonly property int appIconSize: ({ small: 24, medium: 32, large: 40 })[Preferences.dockSize] ?? 32
        readonly property int mergedHeight: Math.max(height, appIconSize + 14)
        // The bar's thickness on a monitor (its height; its width at a side)
        function heightOf(screen: string): int {
            return Preferences.barStyleOf(screen) === "merged" ? mergedHeight : height;
        }
    }
}
