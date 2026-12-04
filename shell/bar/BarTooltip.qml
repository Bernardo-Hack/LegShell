import Quickshell
import QtQuick
import qs.theme
import qs.components
import qs.services

// This bar's floating hint (services/Tooltip.qml): a small box under the
// widget the mouse is over (above it, with the bar at the bottom). Doesn't
// take clicks.
PopupWindow {
    id: root

    required property var bar

    // Tooltip's item, when it's on this bar
    readonly property Item target: Tooltip.shown && Tooltip.item?.QsWindow.window === bar ? Tooltip.item : null
    readonly property bool upward: bar.atBottom

    // A popup's place is set when it opens: for another widget it closes and
    // opens again there
    property Item at: null
    onTargetChanged: {
        visible = false;
        at = target;
        if (target) Qt.callLater(() => { if (root.at && root.at === root.target) root.visible = true; });
    }

    anchor.item: at
    anchor.rect: Qt.rect(0, upward ? -Theme.spacing.sm : 0, at?.width ?? 0, (at?.height ?? 0) + Theme.spacing.sm)
    anchor.edges: upward ? Edges.Top : Edges.Bottom
    anchor.gravity: upward ? Edges.Top : Edges.Bottom

    visible: false
    color: "transparent"
    implicitWidth: box.width
    implicitHeight: box.height
    mask: Region {}

    Rectangle {
        id: box
        width: label.width + Theme.spacing.md * 2
        height: label.contentHeight + Theme.spacing.sm * 2
        radius: Theme.radius.md
        color: Theme.colors.panel
        border.width: 1
        border.color: Qt.alpha(Theme.colors.outline, 0.5)

        BarText {
            id: label
            anchors.centerIn: parent
            text: Tooltip.text
            bold: false
            // Long ones wrap
            width: Math.min(implicitWidth, 420)
            wrapMode: Text.Wrap
            lineHeight: 1.15
        }

        // Fades in
        NumberAnimation on opacity {
            id: fade
            from: 0
            to: 1
            duration: Theme.anim.fast
        }
    }
    onVisibleChanged: if (visible) fade.restart()
}
