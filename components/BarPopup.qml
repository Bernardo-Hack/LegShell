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
        visible = true;
        opened();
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
    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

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

        implicitWidth: body.implicitWidth + Theme.spacing.lg * 2
        implicitHeight: body.implicitHeight + Theme.spacing.lg * 2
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

        // The content, sized by its first item
        Item {
            id: body
            anchors.centerIn: parent
            implicitWidth: children.length > 0 ? children[0].implicitWidth : 0
            implicitHeight: children.length > 0 ? children[0].implicitHeight : 0
            width: implicitWidth
            height: implicitHeight
        }
    }
}
