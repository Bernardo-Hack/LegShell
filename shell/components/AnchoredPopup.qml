import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.theme
import qs.components
import qs.services
import "PopupPlace.js" as PopupPlace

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
// cardY / cardWidth / cardHeight, inside an area of innerWidth × innerHeight.
// The window is `pad` px bigger on every side (room for the shadow), so its
// size is the area + pad * 2; only the card takes clicks (mask).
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

    // Room for the shadow around the card (Theme.surface.shadowRoom)
    readonly property int pad: Theme.surface.shadowRoom
    readonly property real innerWidth: width - pad * 2
    readonly property real innerHeight: height - pad * 2

    // The content
    default property alias content: card.contentData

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
    anchor.rect: PopupPlace.rect(anchorItem?.width ?? 0, anchorItem?.height ?? 0,
        sideways !== "" ? sideways : upward ? "top" : "bottom", Theme.spacing.sm, pad, sideways !== "")
    anchor.edges: sideways === "left" ? Edges.Left | Edges.Top
        : sideways === "right" ? Edges.Right | Edges.Top
        : upward ? Edges.Top : Edges.Bottom
    anchor.gravity: sideways === "left" ? Edges.Left | Edges.Bottom
        : sideways === "right" ? Edges.Right | Edges.Bottom
        : upward ? Edges.Top : Edges.Bottom

    visible: false
    color: "transparent"
    mask: Region { item: card }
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

    Surface {
        id: card

        x: root.pad + root.cardX
        y: root.pad + root.cardY
        width: root.cardWidth
        height: root.cardHeight
        clipContent: root.cardClip
        radius: Theme.radius.lg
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
