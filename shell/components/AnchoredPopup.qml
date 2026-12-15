import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.theme
import qs.components
import qs.services

// A card hanging a few px under an item (above it, with `upward`; beside it,
// with `sideways` "left" / "right", for a bar standing at a screen's side): the base of
// the bar's popups (BarPopup: calendar, clock) and of the menus (PopupMenu:
// tray, the launcher's selects). It takes care of:
//   - the anchor (anchorItem) and the side it opens to
//   - a click anywhere else closes it (HyprlandFocusGrab)
//   - the card's look and the panels' opening animation, from the item's side
//   - closedAt / justClosed(): the click that closes it lands on its own button
//     too — that one must not open it again
//   - the keyboard: keyPressed(event) for each key (the grab gives the window
//     the keyboard)
// No floating hints (Tooltip) while it's open.
// The content goes inside the card; place and size the card with cardX /
// cardY / cardWidth / cardHeight.
PopupWindow {
    id: root

    property Item anchorItem: null
    property bool upward: false
    // "" (above / below the item, by upward), "left" or "right": beside the item,
    // its top at the item's top
    property string sideways: ""

    property real cardX: 0
    property real cardY: 0
    property real cardWidth: 0
    property real cardHeight: 0
    property bool cardClip: false
    readonly property alias card: card

    // The content
    default property alias content: card.data

    signal keyPressed(var event)
    // It closed (Esc, a click outside, close()). (Not "closed": windows have one)
    signal dismissed()

    property real closedAt: 0
    function justClosed(): bool { return Date.now() - closedAt < 250; }

    function close() {
        visible = false;
        closedAt = Date.now();
        dismissed();
    }

    anchor.item: anchorItem
    anchor.rect: sideways !== ""
        ? Qt.rect(sideways === "left" ? -Theme.spacing.sm : 0, 0, (anchorItem?.width ?? 0) + Theme.spacing.sm, anchorItem?.height ?? 0)
        : Qt.rect(0, upward ? -Theme.spacing.sm : 0, anchorItem?.width ?? 0, (anchorItem?.height ?? 0) + Theme.spacing.sm)
    anchor.edges: sideways === "left" ? Edges.Left | Edges.Top
        : sideways === "right" ? Edges.Right | Edges.Top
        : upward ? Edges.Top : Edges.Bottom
    anchor.gravity: sideways === "left" ? Edges.Left | Edges.Bottom
        : sideways === "right" ? Edges.Right | Edges.Bottom
        : upward ? Edges.Top : Edges.Bottom

    visible: false
    color: "transparent"
    Component.onDestruction: Tooltip.popupOpened(root, false)

    // A click anywhere outside closes it. The grab only takes once the popup's
    // surface exists: turned on in the same step as "visible", Hyprland gets
    // it with no window and it never activates. So: one turn later.
    HyprlandFocusGrab {
        id: grab
        windows: [root]
        onCleared: if (root.visible) root.close()
    }
    onVisibleChanged: {
        Tooltip.popupOpened(root, visible);
        if (visible) {
            opening.restart();
            Qt.callLater(() => grab.active = root.visible);
        } else {
            grab.active = false;
        }
    }

    Rectangle {
        id: card

        x: root.cardX
        y: root.cardY
        width: root.cardWidth
        height: root.cardHeight
        clip: root.cardClip
        radius: Theme.radius.lg
        color: Theme.colors.panel
        border.width: 1
        border.color: Qt.alpha(Theme.colors.outline, 0.5)
        // Opens like the panels (a bit faster), growing from the item's side
        transformOrigin: root.sideways === "left" ? Item.Right : root.sideways === "right" ? Item.Left
            : root.upward ? Item.Bottom : Item.Top

        PanelEnter { id: opening; target: card; duration: Theme.anim.fast }

        // Keys
        Item {
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => root.keyPressed(event)
        }
    }
}
