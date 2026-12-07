import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.bar.parts

RowLayout {
    id: root

    readonly property string tip: title

    readonly property bool wanted: title !== ""

    property int maxWidth: 300

    readonly property Toplevel toplevel: ToplevelManager.activeToplevel

    readonly property string title: toplevel?.title ?? ""
    readonly property string appId: toplevel?.appId ?? ""

    readonly property DesktopEntry entry: appId ? DesktopEntries.heuristicLookup(appId) : null
    readonly property string iconSource: Quickshell.iconPath(entry?.icon ?? appId, true)

    spacing: Theme.spacing.sm

    IconImage {
        source: root.iconSource
        visible: root.iconSource !== ""
        implicitSize: 16
        Layout.minimumWidth: 16
        Layout.minimumHeight: 16
    }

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
