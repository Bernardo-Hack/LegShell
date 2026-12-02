import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.config
import qs.theme

// A card that opens under a bar widget (above it, with the bar at the bottom):
// the date's calendar (CalendarPopup), the clock's analog clock (ClockPopup).
// Clicking anywhere else or Esc closes it.
//
//   Capsule { id: capsule; MouseArea { ...; onClicked: popup.toggle(capsule) } }
//   BarPopup {
//       id: popup
//       onOpened: ...                       // e.g. back to today
//       onKeyPressed: event => { ... event.accepted = true; }   // keys besides Esc
//       ColumnLayout { ... }                // the content (its implicit size = the card's)
//   }
PopupWindow {
    id: root

    property Item anchorItem: null
    readonly property bool upward: Preferences.barPosition === "bottom"

    // The content goes in here
    default property alias content: body.data

    signal opened()
    signal keyPressed(var event)

    // When it closed (the click that closes it, on the widget, must not reopen it)
    property real closedAt: 0

    function open(item) {
        anchorItem = item;
        animate = false;
        visible = true;
        opened();
        // The window starts at the content's size; the size animates only
        // from the next change on (not while opening)
        roomWidth = targetWidth;
        roomHeight = targetHeight;
        Qt.callLater(() => animate = root.visible);
    }
    function close() {
        visible = false;
        closedAt = Date.now();
    }
    function toggle(item) {
        if (visible) close();
        else if (Date.now() - closedAt > 250) open(item);
    }

    anchor.item: anchorItem
    anchor.rect: Qt.rect(0, upward ? -Theme.spacing.sm : 0, anchorItem?.width ?? 0, (anchorItem?.height ?? 0) + Theme.spacing.sm)
    anchor.edges: upward ? Edges.Top : Edges.Bottom
    anchor.gravity: upward ? Edges.Top : Edges.Bottom

    visible: false
    color: "transparent"

    // ===== Size =====
    // The card follows its content's size, ANIMATED (a page switch in the
    // clock panel). The window doesn't follow it frame by frame — resizing a
    // popup window every frame is jumpy: it only grows, to the biggest size
    // shown since it opened, and the card resizes inside it. The empty part
    // lets clicks through (mask) and is see-through, so it doesn't show.
    readonly property real targetWidth: body.implicitWidth + Theme.spacing.lg * 2
    readonly property real targetHeight: body.implicitHeight + Theme.spacing.lg * 2
    property real roomWidth: 0
    property real roomHeight: 0
    onTargetWidthChanged: roomWidth = Math.max(roomWidth, targetWidth)
    onTargetHeightChanged: roomHeight = Math.max(roomHeight, targetHeight)
    property bool animate: false

    implicitWidth: Math.max(1, roomWidth)
    implicitHeight: Math.max(1, roomHeight)
    mask: Region { item: card }

    // Clicking anywhere else closes it (activated once the popup is mapped)
    HyprlandFocusGrab {
        id: grab
        windows: [root]
        onCleared: if (root.visible) root.close()
    }
    onVisibleChanged: {
        if (visible) {
            opening.restart();
            Qt.callLater(() => grab.active = root.visible);
        } else {
            grab.active = false;
        }
    }

    Rectangle {
        id: card

        // Centered over the widget; hanging from the bar's side of the window
        x: Math.round((root.width - width) / 2)
        y: root.upward ? root.height - height : 0
        width: root.targetWidth
        height: root.targetHeight
        Behavior on width { enabled: root.animate; Anim {} }
        Behavior on height { enabled: root.animate; Anim {} }
        clip: true
        radius: Theme.radius.lg
        color: Theme.colors.panel
        border.width: 1
        border.color: Qt.alpha(Theme.colors.outline, 0.5)
        transformOrigin: root.upward ? Item.Bottom : Item.Top

        PanelEnter { id: opening; target: card; duration: Theme.anim.fast }

        // Keys (the focus grab gives this window the keyboard)
        Item {
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    root.close();
                    event.accepted = true;
                } else {
                    root.keyPressed(event);
                }
            }
        }

        // The content, sized by its first item. Pinned to the top: while the
        // card resizes, what stays (the clock panel's tabs) doesn't move
        Item {
            id: body
            anchors { top: parent.top; topMargin: Theme.spacing.lg; horizontalCenter: parent.horizontalCenter }
            implicitWidth: children.length > 0 ? children[0].implicitWidth : 0
            implicitHeight: children.length > 0 ? children[0].implicitHeight : 0
            width: implicitWidth
            height: implicitHeight
        }
    }
}
