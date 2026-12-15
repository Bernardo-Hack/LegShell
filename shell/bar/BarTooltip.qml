import Quickshell
import QtQuick
import qs.theme
import qs.components
import qs.services
import "../components/PopupPlace.js" as PopupPlace

PopupWindow {
    id: root

    required property var bar

    readonly property Item target: Tooltip.shown && Tooltip.item?.QsWindow.window === bar ? Tooltip.item : null
    readonly property bool upward: bar.atBottom
    readonly property string sideways: bar.popupSide ?? ""
    readonly property int edge: sideways === "left" ? Edges.Left : sideways === "right" ? Edges.Right : upward ? Edges.Top : Edges.Bottom

    property Item at: null
    onTargetChanged: {
        visible = false;
        at = target;
        if (target) Qt.callLater(() => { if (root.at && root.at === root.target) root.visible = true; });
    }

    readonly property string side: sideways !== "" ? sideways : upward ? "top" : "bottom"
    readonly property var pads: PopupPlace.tipPads(side, Theme.spacing.sm, Theme.surface.shadowRoom)
    anchor.item: at
    anchor.rect: PopupPlace.rect(at?.width ?? 0, at?.height ?? 0, side, Theme.spacing.sm, pads.near, false)
    anchor.edges: edge
    anchor.gravity: edge

    visible: false
    color: "transparent"
    implicitWidth: box.width + pads.left + pads.right
    implicitHeight: box.height + pads.top + pads.bottom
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
