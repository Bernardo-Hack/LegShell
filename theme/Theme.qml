pragma Singleton

import Quickshell
import Quickshell.Io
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

    // ===== Curve from Hyprland's config =====
    // Reads the bezier curves from animations.lua and takes the one the "global"
    // animation uses. A Hyprland bezier is two control points between (0,0) and
    // (1,1) — exactly what QML's Easing.BezierSpline takes, so it's the same curve.
    // Spring curves have no exact QML equivalent and are ignored.
    // Also understands the old hyprland.conf syntax (bezier = name, x1, y1, x2, y2).
    // The file is watched: change the curve in Hyprland and the shell follows.
    readonly property string hyprAnimationsFile:
        (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/hypr/config/animations.lua"

    // Used when the file or the curve can't be found (a gentle ease-out)
    readonly property var fallbackMotion: ({ name: "fallback", curve: [0.25, 1, 0.5, 1, 1, 1], duration: 300 })
    property var motion: fallbackMotion

    FileView {
        path: root.hyprAnimationsFile
        blockLoading: true   // read before the first frame (no fallback "flash")
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            root.motion = root.parseMotion(text());
            console.info(`Theme: animation curve "${root.motion.name}" [${root.motion.curve.slice(0, 4).join(", ")}], ${root.motion.duration} ms`);
        }
        onLoadFailed: root.motion = root.fallbackMotion
    }

    function parseMotion(text: string): var {
        const curves = {};
        const patterns = [
            // hl.curve("prnBezier", { type = "bezier", points = { {0.5, 0}, {0.25, 1} } })
            /hl\.curve\(\s*"([^"]+)"\s*,[^\n]*?type\s*=\s*"bezier"[^\n]*?\{\s*\{\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\}\s*,\s*\{\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\}/g,
            // bezier = prnBezier, 0.5, 0, 0.25, 1
            /^\s*bezier\s*=\s*([\w.-]+)\s*,\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)/gm
        ];
        for (const re of patterns) {
            let m;
            while ((m = re.exec(text)) !== null)
                curves[m[1]] = [+m[2], +m[3], +m[4], +m[5], 1, 1];
        }

        // Which curve "global" uses (Lua or hyprland.conf syntax)
        const global = text.match(/leaf\s*=\s*"global"[^\n]*?bezier\s*=\s*"([^"]+)"/)
            ?? text.match(/^\s*animation\s*=\s*global\s*,\s*\d+\s*,\s*[\d.]+\s*,\s*([\w.-]+)/m);
        const name = global?.[1] ?? "";
        // Its speed: Hyprland counts in 100 ms steps (speed = 3 → 300 ms)
        const speed = text.match(/leaf\s*=\s*"global"[^\n]*?speed\s*=\s*([\d.]+)/)
            ?? text.match(/^\s*animation\s*=\s*global\s*,\s*\d+\s*,\s*([\d.]+)/m);
        const duration = speed ? Math.round(+speed[1] * 100) : 300;
        if (curves[name]) return { name, curve: curves[name], duration };
        console.warn(`Theme: bezier curve "${name}" not found in ${hyprAnimationsFile}; using the fallback`);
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
    }
}
