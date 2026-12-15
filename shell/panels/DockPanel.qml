import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import qs.config
import qs.theme
import qs.components
import qs.services
import "../components/PopupPlace.js" as PopupPlace

// The dock: the pinned apps and the open ones (services/Dock.qml, shown by
// components/DockApps.qml), one per monitor, at the bottom, left or right
// (Configurações → Painéis). Not on a monitor whose bar is a merged one: the apps
// are in that bar already.
//
// Hiding (Preferences.dockHide): "windows" = it slides out of the screen when a
// window in view touches its area (or one is fullscreen); "always" = always
// out; "never" = always there. Out, it leaves a thin strip at the screen's
// edge: the mouse there brings it back, and it stays while the mouse is on it
// (or its menu is open).
// It doesn't keep space for itself (windows use the whole screen), but sits
// inside the space the bar keeps (a bar at the bottom: the dock above it).
Scope {
    Variants {
        // (not on a monitor whose bar has the apps)
        model: Dock.dockOn ? Quickshell.screens.filter(s => !Preferences.barHasApps(s.name)) : []

        PanelWindow {
            id: window

            required property var modelData
            screen: modelData

            readonly property string side: Preferences.dockPosition
            readonly property bool vertical: side !== "bottom"

            // ===== Sizes =====
            readonly property int iconSize: Theme.bar.appIconSize
            readonly property int cell: iconSize + Theme.spacing.md * 2
            readonly property int pad: Theme.spacing.sm + 2
            readonly property int edgeGap: Theme.spacing.sm + 2
            readonly property int thickness: cell + pad * 2

            readonly property int length: apps.length + pad * 2
            // The card and its gap to the screen's edge, across the dock
            readonly property int across: thickness + edgeGap
            // Room for the card's shadow: along the dock, and on the side
            // towards the middle of the screen (Theme.surface.shadowRoom)
            readonly property int room: Theme.surface.shadowRoom

            anchors.bottom: side === "bottom"
            anchors.left: side === "left"
            anchors.right: side === "right"
            implicitWidth: vertical ? across + room : length + room * 2
            implicitHeight: vertical ? length + room * 2 : across + room

            // Respects the bar's space, keeps none
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: 0
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "qs-dock"
            color: "transparent"
            visible: Dock.apps.length > 0

            // ===== Shown or out =====
            // Its area on the compositor's map (what windows are checked against)
            readonly property var res: Dock.reserved[modelData.name] ?? [0, 0, 0, 0]
            readonly property rect area: {
                const x0 = modelData.x + res[0], y0 = modelData.y + res[1];
                const w = modelData.width - res[0] - res[2], h = modelData.height - res[1] - res[3];
                // (the card and its gap, not the room for the shadow)
                if (side === "left") return Qt.rect(x0, y0 + (h - length) / 2, across, length);
                if (side === "right") return Qt.rect(x0 + w - across, y0 + (h - length) / 2, across, length);
                return Qt.rect(x0 + (w - length) / 2, y0 + h - across, length, across);
            }
            readonly property bool covered: Preferences.dockHide === "always"
                || (Preferences.dockHide === "windows" && Dock.covered(modelData.name, area))
            readonly property bool held: hover.hovered || apps.busy
            readonly property bool wanted: Preferences.dockHide === "never" || !covered || held

            // Out a moment after it stops being wanted (not while passing by)
            property bool shown: true
            onWantedChanged: {
                if (wanted) {
                    hideLater.stop();
                    shown = true;
                } else {
                    hideLater.restart();
                }
            }
            Timer {
                id: hideLater
                interval: 500
                onTriggered: window.shown = window.wanted
            }

            // Out: only a strip at the screen's edge takes the mouse. In: the
            // card and its gap to the edge (the mouse resting at the edge keeps
            // it in), not the room for the shadow
            readonly property int strip: 3
            mask: Region { item: shown ? whole : edgeStrip }
            Item {
                id: whole
                x: window.side === "left" ? 0 : window.room
                y: window.room
                width: window.vertical ? window.across : window.length
                height: window.vertical ? window.length : window.across
            }
            Item {
                id: edgeStrip
                x: window.side === "right" ? window.width - window.strip : 0
                y: window.side === "bottom" ? window.height - window.strip : 0
                width: window.vertical ? window.strip : window.width
                height: window.vertical ? window.height : window.strip
            }

            HoverHandler { id: hover }

            // ===== The card =====
            Surface {
                id: card

                // Out: past the screen's edge, its shadow too
                readonly property real outBy: window.shown ? 0 : window.across + window.room
                width: window.vertical ? window.thickness : window.length
                height: window.vertical ? window.length : window.thickness
                x: window.side === "left" ? window.edgeGap - outBy
                    : window.side === "right" ? window.room + outBy : window.room
                y: window.side === "bottom" ? window.room + outBy : window.room
                Behavior on x { Anim { duration: Theme.anim.normal } }
                Behavior on y { Anim { duration: Theme.anim.normal } }

                // Concentric with the icons' highlight (DockApps: radius md, 2 px
                // inside its cell): its radius plus the gap to the card's edge,
                // so the room around the end icons is the same as along the sides
                radius: Theme.radius.md > 0
                    ? Math.min(Theme.radius.md + window.pad + 2, Theme.radius.pill(window.thickness)) : 0

                DockApps {
                    id: apps
                    x: window.pad
                    y: window.pad
                    side: window.side
                    iconSize: window.iconSize
                    cell: window.cell
                }
            }

            // ===== Name hint =====
            DockTooltip { dock: window }
        }
    }

    // The bar's hint box (services/Tooltip.qml), hanging from the dock's icon
    // towards the middle of the screen
    component DockTooltip: PopupWindow {
        id: tip

        required property var dock

        readonly property Item target: Tooltip.shown && Tooltip.item?.QsWindow.window === dock ? Tooltip.item : null
        property Item at: null
        onTargetChanged: {
            visible = false;
            at = target;
            if (target) Qt.callLater(() => { if (tip.at && tip.at === tip.target) tip.visible = true; });
        }

        readonly property int edge: dock.side === "left" ? Edges.Right : dock.side === "right" ? Edges.Left : Edges.Top
        // Room for the shadow around the box, except towards the icon: the
        // window must not cover it (PopupPlace.tipPads)
        readonly property string place: dock.side === "left" ? "right" : dock.side === "right" ? "left" : "top"
        readonly property var pads: PopupPlace.tipPads(place, Theme.spacing.sm, Theme.surface.shadowRoom)
        anchor.item: at
        anchor.rect: PopupPlace.rect(at?.width ?? 0, at?.height ?? 0, place, Theme.spacing.sm, pads.near, false)
        anchor.edges: edge
        anchor.gravity: edge

        visible: false
        color: "transparent"
        implicitWidth: box.width + pads.left + pads.right
        implicitHeight: box.height + pads.top + pads.bottom
        mask: Region { item: box }

        Surface {
            id: box
            x: tip.pads.left
            y: tip.pads.top
            width: label.width + Theme.spacing.md * 2
            height: label.contentHeight + Theme.spacing.sm * 2
            radius: Theme.radius.md

            BarText {
                id: label
                anchors.centerIn: parent
                text: Tooltip.text
                bold: false
                font.pixelSize: Theme.font.size.small
                width: Math.min(implicitWidth, 320)
                elide: Text.ElideRight
            }
        }
    }
}
