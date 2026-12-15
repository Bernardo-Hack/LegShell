import Quickshell
import QtQuick
import qs.theme
import qs.services
import "PopupPlace.js" as PopupPlace

// The hover hint box (services/Tooltip.qml) for a window that isn't a bar,
// like the launcher: it hangs above the item the mouse is over, when that
// item lives in "host". The bar has its own (bar/BarTooltip.qml), which also
// knows which side of the screen the bar is on.
//
//   WindowTip { host: window }
//
// Report the hover with Tooltip.show(item, text) / Tooltip.hide(item)
// (bar/parts/BarTip.qml does it with a HoverHandler).
PopupWindow {
    id: root

    required property var host

    readonly property Item target: Tooltip.shown && Tooltip.item?.QsWindow.window === host ? Tooltip.item : null

    // Re-anchored while hidden, then shown on the next frame (a visible popup
    // can't move to another item)
    property Item at: null
    onTargetChanged: {
        visible = false;
        at = target;
        if (target) Qt.callLater(() => { if (root.at && root.at === root.target) root.visible = true; });
    }

    // Room for the shadow, except towards the item (PopupPlace.tipPads)
    readonly property var pads: PopupPlace.tipPads("top", Theme.spacing.sm, Theme.surface.shadowRoom)
    anchor.item: at
    anchor.rect: PopupPlace.rect(at?.width ?? 0, at?.height ?? 0, "top", Theme.spacing.sm, pads.near, false)
    anchor.edges: Edges.Top
    anchor.gravity: Edges.Top

    visible: false
    color: "transparent"
    implicitWidth: box.width + pads.left + pads.right
    implicitHeight: box.height + pads.top + pads.bottom
    // Clicks only on the box (the window never covers the item: see pads)
    mask: Region { item: box }

    Surface {
        id: box
        x: root.pads.left
        y: root.pads.top
        width: label.width + Theme.spacing.md * 2
        height: label.contentHeight + Theme.spacing.sm * 2
        radius: Theme.radius.md

        BarText {
            id: label
            anchors.centerIn: parent
            text: Tooltip.text
            bold: false
            width: Math.min(implicitWidth, 420)
            wrapMode: Text.Wrap
            lineHeight: 1.15
        }

        NumberAnimation on opacity {
            id: fade
            from: 0
            to: 1
            duration: Theme.anim.fast
        }
    }
    onVisibleChanged: if (visible) fade.restart()
}
