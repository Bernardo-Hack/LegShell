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
    //
    // A change fades in (Theme.anim.fade, ease in-out: a cross-fade, like the
    // wallpaper's): each color has a Behavior, so they aren't readonly (don't
    // assign them: change ColorScheme). Not at startup: the first colors
    // appear as they are (see fadeColors). The Behaviors spell their animation
    // out: components/ColorAnim.qml imports the theme, and an inline component
    // isn't a type yet while this singleton loads.
    readonly property QtObject colors: QtObject {
        readonly property var c: ColorScheme.colors

        property color primary: c.primary
        property color primaryText: c.primaryText
        property color secondary: c.secondary
        property color secondaryText: c.secondaryText
        property color tertiary: c.tertiary
        property color tertiaryText: c.tertiaryText
        property color error: c.error
        property color errorText: c.errorText

        property color surface: c.surface                    // bar / panel background
        property color surfaceText: c.surfaceText            // main text
        property color surfaceVariant: c.surfaceVariant      // background of "pills", buttons
        property color surfaceVariantText: c.surfaceVariantText // secondary text
        property color outline: c.outline                    // borders, separators
        property color shadow: c.shadow
        property color hover: c.hover
        property color hoverText: c.hoverText

        Behavior on primary { enabled: root.fadeColors; ColorAnimation { duration: root.anim.fade; easing.type: Easing.InOutQuad } }
        Behavior on primaryText { enabled: root.fadeColors; ColorAnimation { duration: root.anim.fade; easing.type: Easing.InOutQuad } }
        Behavior on secondary { enabled: root.fadeColors; ColorAnimation { duration: root.anim.fade; easing.type: Easing.InOutQuad } }
        Behavior on secondaryText { enabled: root.fadeColors; ColorAnimation { duration: root.anim.fade; easing.type: Easing.InOutQuad } }
        Behavior on tertiary { enabled: root.fadeColors; ColorAnimation { duration: root.anim.fade; easing.type: Easing.InOutQuad } }
        Behavior on tertiaryText { enabled: root.fadeColors; ColorAnimation { duration: root.anim.fade; easing.type: Easing.InOutQuad } }
        Behavior on error { enabled: root.fadeColors; ColorAnimation { duration: root.anim.fade; easing.type: Easing.InOutQuad } }
        Behavior on errorText { enabled: root.fadeColors; ColorAnimation { duration: root.anim.fade; easing.type: Easing.InOutQuad } }
        Behavior on surface { enabled: root.fadeColors; ColorAnimation { duration: root.anim.fade; easing.type: Easing.InOutQuad } }
        Behavior on surfaceText { enabled: root.fadeColors; ColorAnimation { duration: root.anim.fade; easing.type: Easing.InOutQuad } }
        Behavior on surfaceVariant { enabled: root.fadeColors; ColorAnimation { duration: root.anim.fade; easing.type: Easing.InOutQuad } }
        Behavior on surfaceVariantText { enabled: root.fadeColors; ColorAnimation { duration: root.anim.fade; easing.type: Easing.InOutQuad } }
        Behavior on outline { enabled: root.fadeColors; ColorAnimation { duration: root.anim.fade; easing.type: Easing.InOutQuad } }
        Behavior on shadow { enabled: root.fadeColors; ColorAnimation { duration: root.anim.fade; easing.type: Easing.InOutQuad } }
        Behavior on hover { enabled: root.fadeColors; ColorAnimation { duration: root.anim.fade; easing.type: Easing.InOutQuad } }
        Behavior on hoverText { enabled: root.fadeColors; ColorAnimation { duration: root.anim.fade; easing.type: Easing.InOutQuad } }

        // Background of the bar and panels: "surface" with the transparency
        // chosen in Configurações → Aparência (Preferences.opacity), which
        // fades too (a theme going from glass to solid)
        property real panelOpacity: Preferences.opacity
        Behavior on panelOpacity { enabled: root.fadeColors; NumberAnimation { duration: root.anim.fade; easing.type: Easing.InOutQuad } }
        readonly property color panel: Qt.alpha(surface, panelOpacity)
        // Darkens the screen behind a full-screen dialog or menu
        readonly property color scrim: Qt.alpha("black", 0.45)
    }

    // Off for the first second: the colors read at startup (or the wallpaper's,
    // a moment later) show up at once instead of fading in from the fallback
    property bool fadeColors: false
    Timer {
        running: true
        interval: 1000
        onTriggered: root.fadeColors = true
    }

    // True while the colors fade (components/ColorAnim.qml follows them at once)
    property bool colorsFading: false
    Timer {
        id: fadeEnd
        interval: root.anim.fade
        onTriggered: root.colorsFading = false
    }
    Connections {
        target: ColorScheme
        function onColorsChanged() {
            if (!root.fadeColors) return;
            root.colorsFading = true;
            fadeEnd.restart();
        }
    }

    // Fonts
    readonly property QtObject font: QtObject {
        readonly property string family: Preferences.fontFamily   // Configurações → Aparência → Fonte
        readonly property string mono: "FantasqueSansM Nerd Font" // also works for icons
        readonly property QtObject weight: QtObject {
            readonly property int normal: Font.Normal
            readonly property int bold: Font.Bold
        }
        readonly property QtObject size: QtObject {
            // Configurações → Aparência → Fonte (size) (Preferences.fontSize, default 12)
            readonly property int normal: Preferences.fontSize
            readonly property int small: normal - 2
            readonly property int large: normal + 2
            readonly property int icon: 16   // EVEN, like bar.itemHeight: centered on whole pixels
        }
    }

    // Spacing
    // Scaled by the theme's density (Configurações → Aparência → Densidade):
    // compact 75%, normal, spacious 125%.
    readonly property QtObject spacing: QtObject {
        readonly property real scale: ({ compact: 0.75, normal: 1, spacious: 1.25 })[Preferences.density] ?? 1
        readonly property int xs: Math.max(1, Math.round(2 * scale))
        readonly property int sm: Math.round(4 * scale)
        readonly property int md: Math.round(8 * scale)
        readonly property int lg: Math.round(12 * scale)
        readonly property int xl: Math.round(16 * scale)
    }

    // Surfaces
    // How components/Surface.qml draws the background of the bar, panels,
    // popups and cards: the outline and the texture chosen in the theme.
    readonly property QtObject surface: QtObject {
        readonly property bool bold: Preferences.border === "bold"
        readonly property int borderWidth: ({ none: 0, thin: 1, bold: 2 })[Preferences.border] ?? 1
        // The outline in each of its two colors (Preferences.borderColor picks
        // one; the windows' border uses both: services/WindowLook.qml)
        readonly property color primaryBorder: Qt.alpha(root.colors.primary, bold ? 1 : 0.7)
        readonly property color outlineBorder: Qt.alpha(root.colors.outline, bold ? 0.9 : 0.5)
        readonly property color borderColor: Preferences.borderColor === "primary"
            ? primaryBorder : outlineBorder
        // A white tile (assets/textures, made by tools/gen-textures.py), tinted
        // with the text color and drawn at textureOpacity. "" = no texture.
        readonly property string texture: Preferences.texture === "none" ? ""
            : Qt.resolvedUrl(`../assets/textures/${Preferences.texture}.png`)
        readonly property real textureOpacity: ({ light: 0.12, medium: 0.22, strong: 0.36 })[Preferences.textureStrength] ?? 0.22

        // Buttons (components/PillButton.qml) solid in their accent color
        // instead of tinted (Preferences.buttons)
        readonly property bool filledButtons: Preferences.buttons === "filled"

        // The shadow under them (Preferences.shadow: none / soft / strong):
        // how far it spreads (px), how far down it falls, and how dark it is
        readonly property bool shadow: Preferences.shadow !== "none"
        readonly property int shadowBlur: ({ soft: 14, strong: 24 })[Preferences.shadow] ?? 0
        readonly property int shadowOffset: ({ soft: 3, strong: 6 })[Preferences.shadow] ?? 0
        readonly property real shadowOpacity: ({ soft: 0.6, strong: 0.95 })[Preferences.shadow] ?? 0
        // Hyprland blurs what's behind every pixel of the shell's panels that
        // is more opaque than the blur rule's ignore_alpha (0.28,
        // hypr/legshell/shell.lua). The darkest part of a shadow went past it
        // and got a blurred band behind it, like a second panel. With the blur
        // on, a shadow's darkest pixel (with whatever is under it in its
        // window: Surface.backdrop) stays at most this. ignore_alpha can't go
        // up instead: at 70% transparency the panels themselves are 0.3.
        readonly property real shadowPeakMax: Preferences.blur ? 0.26 : 1
        // Room a window keeps around its surface so the shadow isn't cut by
        // the window's edge (0 without shadow). See docs/development.md.
        // (the blur's faint tail reaches about 1.4 × shadowBlur)
        readonly property int shadowRoom: shadow ? Math.round(shadowBlur * 1.4) + shadowOffset : 0
    }

    // Corner Radius
    // All follow ONE setting, Preferences.radius (the "lg" value, 12px by
    // default), changed in the launcher's Configurações → Aparência.
    readonly property QtObject radius: QtObject {
        readonly property int lg: Preferences.radius
        readonly property int md: Math.round(lg * 2 / 3)   // 8 at the default
        readonly property int sm: Math.round(lg / 3)       // 4 at the default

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
        // A theme change: the wallpaper's cross-fade and the colors' fade
        readonly property int fade: slow * 2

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
        readonly property int padding: 8        // distance from the screen edges
        // Height of capsules and buttons: 24, more when the text is bigger (always
        // even, so the 16px icons sit exactly in the middle)
        readonly property int itemHeight: Math.max(24, 2 * Math.ceil((root.font.size.normal + 12) / 2))
        // A merged bar (widgets + the dock's apps) is thicker: its apps' icons are
        // the dock's size (Preferences.dockSize), with room around them
        readonly property int appIconSize: ({ small: 24, medium: 32, large: 40 })[Preferences.dockSize] ?? 32
        readonly property int mergedHeight: Math.max(height, appIconSize + 14)
        // The outline on the bar's inner edge (the theme's border). The bar is
        // that much thicker, so the items keep the same room on both sides of
        // them (bar/Bar.qml leaves it out of their area)
        readonly property int border: root.surface.borderWidth
        // The bar's thickness on a monitor (its height; its width at a side)
        function heightOf(screen: string): int {
            return (Preferences.barStyleOf(screen) === "merged" ? mergedHeight : height) + border;
        }
    }
}
