import QtQuick
import QtQuick.Effects
import qs.theme

// The background of the shell's bar, panels, cards and popups: the panel color
// (surface with the theme's transparency), the theme's outline, its texture and
// its shadow (Configurações → Aparência → Tema; the values are in
// Theme.surface). Use it instead of a Rectangle with those, so everything
// follows the theme the same way. color, radius (and the per-corner ones) and
// border work as in a Rectangle; set border.width: 0 for no outline, or
// another border.color to mark it.
//
//   Surface { radius: Theme.radius.lg; width: 300; height: 200 }
//
// Children go into contentItem, on top of the background and its texture.
// To cut them at the surface's edges use clipContent: true, NOT clip (that
// would cut the shadow too).
//
// The shadow is drawn outside the surface, so its window needs room around
// it: Theme.surface.shadowRoom px on each side where there's space, with a
// mask so that room lets clicks through. shadow: false for a surface that
// never shows one (the bar: its window is its own size).
Item {
    id: root

    property bool shadow: true
    property bool clipContent: false
    // How opaque what's drawn under the surface in the same window is (the
    // launcher's dimmed screen): Hyprland sees the two together, so the
    // shadow keeps lighter there (Theme.surface.shadowPeakMax)
    property real backdrop: 0

    property alias color: bg.color
    property alias border: bg.border
    property alias radius: bg.radius
    property alias topLeftRadius: bg.topLeftRadius
    property alias topRightRadius: bg.topRightRadius
    property alias bottomLeftRadius: bg.bottomLeftRadius
    property alias bottomRightRadius: bg.bottomRightRadius

    default property alias contentData: content.data
    readonly property alias contentItem: content

    // ===== Shadow =====
    // A soft dark copy of the shape (RectangularShadow), a bit lower, with the
    // shape itself cut out of it (an inverted mask): it only shows OUTSIDE the
    // surface. Drawn under a see-through surface it would grey it (light
    // themes turned murky). The box is the surface plus the room on every
    // side, the hole the same size, so the mask lines up 1:1.
    Item {
        id: shadowBox

        readonly property int room: Theme.surface.shadowRoom
        readonly property bool on: root.shadow && Theme.surface.shadow && root.width > 0 && root.height > 0

        anchors { fill: parent; margins: -room }
        visible: on
        layer.enabled: on
        layer.effect: MultiEffect {
            maskEnabled: true
            maskInverted: true
            maskSource: hole
            // Smooth (antialiased) edges, like the surface's
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }

        RectangularShadow {
            x: shadowBox.room
            y: shadowBox.room
            width: root.width
            height: root.height
            radius: Math.min(bg.radius, width / 2, height / 2)
            offset: Qt.vector2d(0, Theme.surface.shadowOffset)
            // RectangularShadow's blur reaches about twice as far as
            // MultiEffect's blurMax (what the Theme values were tuned on):
            // half of it, a bit darker, draws the same soft edge. With the
            // full value the shadow became a wide dark halo.
            blur: Theme.surface.shadowBlur / 2
            // As dark as the surface is solid: a see-through panel casts a
            // lighter shadow (it used to come from the panel's own pixels)
            // and never so dark that Hyprland blurs behind it: its darkest
            // pixel (next to the surface) is ~0.8 of its color, and over the
            // backdrop the two add up
            readonly property real cap: (1 - (1 - Theme.surface.shadowPeakMax) / (1 - root.backdrop)) / 0.8
            color: Qt.alpha(Theme.colors.shadow, Math.min(cap, 1,
                Math.min(1, Theme.surface.shadowOpacity * 1.2) * bg.color.a))
        }
    }

    Item {
        id: hole
        anchors.fill: shadowBox
        visible: false
        layer.enabled: shadowBox.on

        Rectangle {
            x: shadowBox.room
            y: shadowBox.room
            width: root.width
            height: root.height
            radius: bg.radius
            topLeftRadius: bg.topLeftRadius
            topRightRadius: bg.topRightRadius
            bottomLeftRadius: bg.bottomLeftRadius
            bottomRightRadius: bg.bottomRightRadius
        }
    }

    // ===== Background =====
    Rectangle {
        id: bg
        anchors.fill: parent
        color: Theme.colors.panel
        border.width: Theme.surface.borderWidth
        border.color: Theme.surface.borderColor

        // ===== Texture =====
        // The tile repeats over the whole surface and is cut to the rounded
        // shape by a mask (a copy of the background's shape). MultiEffect also
        // tints the white tile with the text color, so it shows on dark and
        // light themes. Only exists while a texture is chosen: no texture
        // costs nothing.
        Loader {
            anchors.fill: parent
            active: Theme.surface.texture !== "" && root.width > 0 && root.height > 0

            sourceComponent: Item {
                Image {
                    id: tile
                    anchors.fill: parent
                    source: Theme.surface.texture
                    fillMode: Image.Tile
                    visible: false
                }

                Rectangle {
                    id: shape
                    anchors.fill: parent
                    radius: bg.radius
                    topLeftRadius: bg.topLeftRadius
                    topRightRadius: bg.topRightRadius
                    bottomLeftRadius: bg.bottomLeftRadius
                    bottomRightRadius: bg.bottomRightRadius
                    layer.enabled: true
                    visible: false
                }

                MultiEffect {
                    anchors.fill: parent
                    source: tile
                    opacity: Theme.surface.textureOpacity
                    colorization: 1
                    colorizationColor: Theme.colors.surfaceText
                    maskEnabled: true
                    maskSource: shape
                    // Smooth (antialiased) edges at the rounded corners
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1
                }
            }
        }
    }

    // ===== Content =====
    Item {
        id: content
        anchors.fill: parent
        clip: root.clipContent
    }
}
