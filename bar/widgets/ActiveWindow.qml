import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.bar.parts

// App icon + title of the focused window.
// Long titles are cut with "…" and scroll on hover.
RowLayout {
    id: root

    // Floating hint (BarWidget shows it with the mouse over the widget)
    readonly property string tip: title   // (the whole of it: the bar may cut it)

    // Only shown when it has something to show (the bar reads it:
    // bar/BarWidget.qml)
    readonly property bool wanted: title !== ""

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
    spacing: Theme.spacing.sm

    IconImage {
        source: root.iconSource
        visible: root.iconSource !== ""
        implicitSize: 16
        // never squeezed by the layout (see the icon in panels/AppLauncher.qml)
        Layout.minimumWidth: 16
        Layout.minimumHeight: 16
    }

    // The title: cut with "…" past maxWidth, scrolling while hovered
    MarqueeText {
        text: root.title
        bold: false
        maxWidth: root.maxWidth
        scrolling: hover.hovered
        speed: 50
        pause: 600

        HoverHandler {
            id: hover
            cursorShape: parent.overflow > 0 ? Qt.SizeHorCursor : Qt.ArrowCursor
        }
    }
}
