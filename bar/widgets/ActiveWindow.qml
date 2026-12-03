import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components

// App icon + title of the focused window.
// Long titles are cut with "…" and scroll on hover.
RowLayout {
    id: root

    // Off on this monitor (Configurações → Barra; the bar sets it). Not
    // "visible": this widget also hides itself (below)
    property bool shown: true

    property int maxWidth: 300

    // Focused window (null if there is none).
    // Uses the Wayland toplevel protocol instead of Hyprland.activeToplevel,
    // because the latter is only filled on the FIRST focus event, so after
    // every reload the bar would stay empty until you switched windows.
    readonly property Toplevel toplevel: ToplevelManager.activeToplevel

    // "?." and "??": if anything along the path is null, fall back to the default instead of erroring.
    readonly property string title: toplevel?.title ?? ""
    readonly property string appId: toplevel?.appId ?? ""

    // appId ("firefox", "kitty"...) → .desktop file → icon name → image path.
    readonly property DesktopEntry entry: appId ? DesktopEntries.heuristicLookup(appId) : null
    readonly property string iconSource: Quickshell.iconPath(entry?.icon ?? appId, true)

    // Hidden from the bar when there is no window (and the layout closes the gap).
    visible: shown && title !== ""
    spacing: Theme.spacing.sm

    IconImage {
        source: root.iconSource
        visible: root.iconSource !== ""
        implicitSize: 16
        // never squeezed by the layout (see the icon in panels/AppLauncher.qml)
        Layout.minimumWidth: 16
        Layout.minimumHeight: 16
    }

    // "Window" that clips the title when it is wider than maxWidth.
    Item {
        id: titleBox

        readonly property real overflow: titleText.implicitWidth - width

        clip: true
        implicitHeight: titleText.implicitHeight
        Layout.preferredWidth: Math.min(titleText.implicitWidth, root.maxWidth)

        BarText {
            id: titleText
            text: root.title
            bold: false

            // No hover: box width + "…".  On hover: full width, so it can scroll.
            width: hover.hovered ? implicitWidth : titleBox.width
            elide: Text.ElideRight
        }

        HoverHandler {
            id: hover
            cursorShape: titleBox.overflow > 0 ? Qt.SizeHorCursor : Qt.ArrowCursor
        }

        // Marquee: wait → scroll to the end → wait → go back. Repeats while hovered.
        SequentialAnimation {
            running: hover.hovered && titleBox.overflow > 0
            loops: Animation.Infinite

            PauseAnimation { duration: 500 }
            NumberAnimation {
                target: titleText; property: "x"
                to: -titleBox.overflow
                duration: Math.max(0, titleBox.overflow) * 20 // ~50px per second (never negative)
            }
            PauseAnimation { duration: 1000 }
            Anim {
                target: titleText; property: "x"
                to: 0
                duration: Theme.anim.slow
            }

            // Mouse left mid-scroll: send the text back to the start.
            onRunningChanged: if (!running) titleText.x = 0
        }
    }
}
