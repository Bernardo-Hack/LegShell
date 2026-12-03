import Quickshell
import QtQuick
import qs.config
import qs.theme
import qs.components

// A card that opens under a bar widget (above it, with the bar at the bottom):
// the date's calendar (CalendarPopup), the clock's panel (ClockPopup).
// Clicking anywhere else or Esc closes it. (The anchor, the grab, the card and
// its animation: AnchoredPopup.)
//
//   Capsule { id: capsule; clickable: true; onClicked: popup.toggle(capsule) }
//   BarPopup {
//       id: popup
//       onOpened: ...                       // e.g. back to today
//       onKeyPressed: event => { ... event.accepted = true; }   // keys besides Esc
//       ColumnLayout { ... }                // the content (its implicit size = the card's)
//   }
AnchoredPopup {
    id: root

    // Opens away from its bar's edge (each monitor's bar has its own: Bar.qml's atBottom)
    upward: anchorItem?.QsWindow.window?.atBottom ?? false

    // The content goes in here (replaces AnchoredPopup's: it's sized from this)
    default property alias content: body.data
    // (a property, not a child: a child would go into the default property
    // above — i.e. into itself)
    property Item bodyItem: Item {
        id: body
        parent: root.card
        // Pinned to the top: while the card resizes, what stays (the clock
        // panel's tabs) doesn't move. Sized by its first item.
        anchors { top: parent?.top; topMargin: Theme.spacing.lg; horizontalCenter: parent?.horizontalCenter }
        implicitWidth: children.length > 0 ? children[0].implicitWidth : 0
        implicitHeight: children.length > 0 ? children[0].implicitHeight : 0
        width: implicitWidth
        height: implicitHeight
    }

    signal opened()

    function open(item) {
        anchorItem = item;
        animate = false;
        visible = true;
        opened();
        // The window starts at the content's size; the size animates only
        // from the next change on (not while opening)
        roomWidth = targetWidth;
        roomHeight = targetHeight;
        settle.restart();
    }
    // The page's content is created as the panel opens (ClockPopup's pages
    // are Loaders): its size arrives a moment later — not animated
    Timer {
        id: settle
        interval: 150
        onTriggered: root.animate = root.visible
    }
    function toggle(item) {
        if (visible) close();
        else if (!justClosed()) open(item);
    }

    onKeyPressed: event => {
        if (event.key === Qt.Key_Escape) {
            close();
            event.accepted = true;
        }
    }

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
    mask: Region { item: root.card }

    // Centered over the widget; hanging from the bar's side of the window
    cardX: Math.round((width - cardWidth) / 2)
    cardY: upward ? height - cardHeight : 0
    cardWidth: targetWidth
    cardHeight: targetHeight
    cardClip: true
    Behavior on cardWidth { enabled: root.animate; Anim {} }
    Behavior on cardHeight { enabled: root.animate; Anim {} }

}
