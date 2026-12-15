import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import qs.config
import qs.theme
import qs.components
import qs.services

// The dock: the pinned apps and the open ones (services/Dock.qml, shown by
// components/DockApps.qml), one per monitor, at the bottom, left or right
// (Configurações → Barra e dock). Not on a monitor whose bar is a merged one: the apps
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

            anchors.bottom: side === "bottom"
            anchors.left: side === "left"
            anchors.right: side === "right"
            implicitWidth: vertical ? thickness + edgeGap : length
            implicitHeight: vertical ? length : thickness + edgeGap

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
                if (side === "left") return Qt.rect(x0, y0 + (h - implicitHeight) / 2, implicitWidth, implicitHeight);
                if (side === "right") return Qt.rect(x0 + w - implicitWidth, y0 + (h - implicitHeight) / 2, implicitWidth, implicitHeight);
                return Qt.rect(x0 + (w - implicitWidth) / 2, y0 + h - implicitHeight, implicitWidth, implicitHeight);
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
            // whole window (with the gap to the edge: the mouse resting at the
            // edge keeps it in)
            readonly property int strip: 3
            mask: Region { item: shown ? whole : edgeStrip }
            Item {
                id: whole
                anchors.fill: parent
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
            Rectangle {
                id: card

                readonly property real outBy: window.shown ? 0 : (window.vertical ? width : height) + window.edgeGap
                width: window.vertical ? window.thickness : window.length
                height: window.vertical ? window.length : window.thickness
                x: window.side === "left" ? window.edgeGap - (window.shown ? 0 : outBy)
                    : window.side === "right" ? (window.shown ? 0 : outBy) : 0
                y: window.side === "bottom" ? (window.shown ? 0 : outBy) : 0
                Behavior on x { Anim { duration: Theme.anim.normal } }
                Behavior on y { Anim { duration: Theme.anim.normal } }

                radius: Math.min(Theme.radius.lg * 1.5, Theme.radius.pill(window.thickness))
                color: Theme.colors.panel
                border.width: 1
                border.color: Qt.alpha(Theme.colors.outline, 0.5)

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
        anchor.item: at
        anchor.rect: Qt.rect(dock.side === "right" ? -Theme.spacing.sm : 0, dock.side === "bottom" ? -Theme.spacing.sm : 0,
                             (at?.width ?? 0) + (dock.vertical ? Theme.spacing.sm : 0), (at?.height ?? 0) + (dock.vertical ? 0 : Theme.spacing.sm))
        anchor.edges: edge
        anchor.gravity: edge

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
                font.pixelSize: Theme.font.size.small
                width: Math.min(implicitWidth, 320)
                elide: Text.ElideRight
            }
        }
    }
}
