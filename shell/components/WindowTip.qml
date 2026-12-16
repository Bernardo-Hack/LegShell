import Quickshell
import QtQuick
import qs.theme
import qs.services
import "PopupPlace.js" as PopupPlace

// The hover hint box (services/Tooltip.qml) for one window: it hangs beside
// the item the mouse is over, when that item lives in "host". One per bar,
// per dock and in the launcher.
//
//   WindowTip { host: window }                   // above the item
//   WindowTip { host: window; side: "right" }    // beside it (a dock on the left)
//
// Report the hover with Tooltip.show(item, text) / Tooltip.hide(item)
// (bar/parts/BarTip.qml does it with a HoverHandler).
PopupWindow {
    id: root

    required property var host
    // Where the box goes from the item: "top" | "bottom" | "left" | "right"
    property string side: "top"
    // Small text on one line, cut with "…" (the dock's app names)
    property bool compact: false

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
    readonly property var pads: PopupPlace.tipPads(side, Theme.spacing.sm, Theme.surface.shadowRoom)
    readonly property int edge: ({ top: Edges.Top, bottom: Edges.Bottom, left: Edges.Left, right: Edges.Right })[side]
    anchor.item: at
    anchor.rect: PopupPlace.rect(at?.width ?? 0, at?.height ?? 0, side, Theme.spacing.sm, pads.near, false)
    anchor.edges: edge
    anchor.gravity: edge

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
            font.pixelSize: root.compact ? Theme.font.size.small : Theme.font.size.normal
            width: Math.min(implicitWidth, root.compact ? 320 : 420)
            wrapMode: root.compact ? Text.NoWrap : Text.Wrap
            elide: root.compact ? Text.ElideRight : Text.ElideNone
            lineHeight: root.compact ? 1 : 1.15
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
