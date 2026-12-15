import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import qs.config
import qs.theme
import qs.components
import qs.services

// The dock: the pinned apps and the open ones (services/Dock.qml), one per
// monitor, at the bottom, left or right (Configurações → Dock).
//
//   click          opens the app / focuses its window / the next of its windows
//   middle click   a new window
//   right click    menu: its windows, new window, pin / unpin, close
//   drag           a pinned app to another place among the pinned ones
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
        model: Dock.dockOn ? Quickshell.screens : []

        PanelWindow {
            id: window

            required property var modelData
            screen: modelData

            readonly property string side: Preferences.dockPosition
            readonly property bool vertical: side !== "bottom"

            // ===== Sizes =====
            readonly property int iconSize: ({ small: 24, medium: 32, large: 40 })[Preferences.dockSize] ?? 40
            readonly property int cell: iconSize + Theme.spacing.md * 2
            readonly property int pad: Theme.spacing.sm + 2
            readonly property int edgeGap: Theme.spacing.sm + 2
            readonly property int thickness: cell + pad * 2

            readonly property var pinnedApps: Dock.apps.filter(a => a.pinned)
            readonly property var openApps: Dock.apps.filter(a => !a.pinned)
            readonly property bool hasSeparator: pinnedApps.length > 0 && openApps.length > 0
            readonly property int length: Dock.apps.length * cell + (hasSeparator ? separatorSize : 0) + pad * 2
            readonly property int separatorSize: Theme.spacing.md * 2 + 1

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
            readonly property bool held: hover.hovered || menu.visible || dragKey !== ""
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

            // ===== Dragging a pinned app =====
            // While dragging, a line marks where it will go (the icons don't
            // move: the one being dragged must keep its mouse)
            property string dragKey: ""
            property int dragTo: -1          // insertion point among the pinned: 0..count
            function placeAt(pos: real): int {
                return Math.max(0, Math.min(pinnedApps.length, Math.round((pos - pad) / cell)));
            }
            function endDrag(commit: bool) {
                if (commit && dragKey !== "") {
                    const from = pinnedApps.findIndex(a => a.key === dragKey);
                    Dock.movePin(dragKey, dragTo > from ? dragTo - 1 : dragTo);
                }
                dragKey = "";
                dragTo = -1;
            }
            // (an app list change rebuilds nothing, but a removed icon can't finish its drag)
            onPinnedAppsChanged: if (dragKey !== "" && !pinnedApps.some(a => a.key === dragKey)) endDrag(false)

            // The icons are kept by key: an app's icon stays the same item while
            // its windows come and go (no hover / tooltip lost on each event)
            readonly property var appByKey: {
                const map = {};
                for (const a of Dock.apps) map[a.key] = a;
                return map;
            }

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

                Flow {
                    anchors.fill: parent
                    anchors.margins: window.pad
                    flow: window.vertical ? Flow.TopToBottom : Flow.LeftToRight

                    Repeater {
                        model: ScriptModel { values: Dock.apps.map(a => a.key) }

                        Item {
                            id: slot

                            required property string modelData
                            required property int index
                            readonly property var app: window.appByKey[modelData] ?? null
                            readonly property bool separatorBefore: window.hasSeparator && index === window.pinnedApps.length
                            readonly property int extra: separatorBefore ? window.separatorSize : 0
                            readonly property bool dragged: window.dragKey !== "" && window.dragKey === modelData
                            readonly property string source: app ? Quickshell.iconPath(app.iconName, true) : ""

                            width: window.cell + (window.vertical ? 0 : extra)
                            height: window.cell + (window.vertical ? extra : 0)

                            Rectangle {
                                visible: slot.separatorBefore
                                color: Qt.alpha(Theme.colors.outline, 0.6)
                                x: Theme.spacing.md
                                y: Theme.spacing.md
                                width: window.vertical ? window.cell - Theme.spacing.md * 2 : 1
                                height: window.vertical ? 1 : window.cell - Theme.spacing.md * 2
                            }

                            Item {
                                id: tile
                                x: window.vertical ? 0 : slot.extra
                                y: window.vertical ? slot.extra : 0
                                width: window.cell
                                height: window.cell
                                opacity: slot.dragged ? 0.4 : 1

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 2
                                    radius: Theme.radius.md
                                    color: slot.app?.focused ? Qt.alpha(Theme.colors.primary, 0.18)
                                        : mouse.containsMouse ? Qt.alpha(Theme.colors.surfaceText, 0.08) : "transparent"
                                    Behavior on color { ColorAnim { duration: Theme.anim.fast } }
                                }

                                IconImage {
                                    anchors.centerIn: parent
                                    implicitSize: window.iconSize
                                    source: slot.source
                                    visible: slot.source !== ""
                                    scale: mouse.pressed && !slot.dragged ? 0.92 : 1
                                    Behavior on scale { Anim { duration: Theme.anim.fast } }
                                }
                                Icon {
                                    anchors.centerIn: parent
                                    visible: slot.source === ""
                                    name: "app-window"
                                    size: Math.round(window.iconSize * 0.7)
                                    color: Theme.colors.surfaceVariantText
                                }

                                // Open windows: a line along the screen's side, split in one
                                // part per window (up to 6). Focused app: in the accent color,
                                // its focused window's part (the first) solid, the others faded
                                Item {
                                    id: windowLine
                                    readonly property int count: Math.min(6, slot.app?.windows.length ?? 0)
                                    readonly property int gap: 2
                                    readonly property real length: window.cell - Theme.spacing.md * 2
                                    readonly property real part: count > 0 ? (length - gap * (count - 1)) / count : 0
                                    visible: count > 0
                                    width: window.vertical ? 3 : length
                                    height: window.vertical ? length : 3
                                    x: window.side === "left" ? 1 : window.side === "right" ? parent.width - width - 1 : (parent.width - width) / 2
                                    y: window.vertical ? (parent.height - height) / 2 : parent.height - height - 1

                                    Repeater {
                                        model: windowLine.count
                                        Rectangle {
                                            required property int index
                                            readonly property real at: index * (windowLine.part + windowLine.gap)
                                            x: window.vertical ? 0 : at
                                            y: window.vertical ? at : 0
                                            width: window.vertical ? 3 : windowLine.part
                                            height: window.vertical ? windowLine.part : 3
                                            radius: 1.5
                                            color: !slot.app?.focused ? Theme.colors.surfaceVariantText
                                                : index === 0 ? Theme.colors.primary : Qt.alpha(Theme.colors.primary, 0.45)
                                            Behavior on width { Anim { duration: Theme.anim.fast } }
                                            Behavior on height { Anim { duration: Theme.anim.fast } }
                                        }
                                    }
                                }

                                MouseArea {
                                    id: mouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

                                    property point pressedAt
                                    onPressed: event => { pressedAt = Qt.point(event.x, event.y); }
                                    onPositionChanged: event => {
                                        if (!pressed || !(pressedButtons & Qt.LeftButton) || !slot.app?.pinned) return;
                                        if (window.dragKey === "" && Math.hypot(event.x - pressedAt.x, event.y - pressedAt.y) < 8) return;
                                        if (window.dragKey === "") Tooltip.hide(null);
                                        window.dragKey = slot.modelData;
                                        const p = mapToItem(card, event.x, event.y);
                                        window.dragTo = window.placeAt(window.vertical ? p.y : p.x);
                                    }
                                    onReleased: window.endDrag(true)
                                    onCanceled: window.endDrag(false)
                                    onClicked: event => {
                                        if (!slot.app || window.dragKey !== "") return;
                                        if (event.button === Qt.RightButton) window.openMenu(slot.app, tile);
                                        else if (event.button === Qt.MiddleButton) Dock.launch(slot.app);
                                        else Dock.activate(slot.app);
                                    }
                                    onContainsMouseChanged: {
                                        if (containsMouse && window.dragKey === "") Tooltip.show(tile, slot.app?.name ?? "");
                                        else Tooltip.hide(tile);
                                    }
                                }
                            }
                        }
                    }
                }

                // Where the dragged app would go
                Rectangle {
                    visible: window.dragKey !== "" && window.dragTo >= 0
                    color: Theme.colors.primary
                    radius: 1
                    readonly property real at: window.pad + window.dragTo * window.cell
                    x: window.vertical ? window.pad + Theme.spacing.md : at - 1
                    y: window.vertical ? at - 1 : window.pad + Theme.spacing.md
                    width: window.vertical ? window.cell - Theme.spacing.md * 2 : 2
                    height: window.vertical ? 2 : window.cell - Theme.spacing.md * 2
                }
            }

            // ===== Name hint =====
            DockTooltip { dock: window }

            // ===== Right-click menu =====
            property var menuApp: null
            function openMenu(app, item) {
                menuApp = app;
                const items = [];
                for (const w of app.windows.slice(0, 8))
                    items.push({ text: w.title || app.name, iconName: "app-window", value: { window: w.address } });
                if (items.length) items.push({ isSeparator: true });
                if (app.entry)
                    items.push({ text: app.windows.length ? I18n.t("Nova janela") : I18n.t("Abrir"), iconName: "plus", value: { action: "launch" } });
                if (app.entry || app.pinned)
                    items.push(app.pinned
                        ? { text: I18n.t("Desafixar da dock"), iconName: "pin-off", value: { action: "unpin" } }
                        : { text: I18n.t("Fixar na dock"), iconName: "pin", value: { action: "pin" } });
                if (app.windows.length)
                    items.push({ text: app.windows.length === 1 ? I18n.t("Fechar janela") : I18n.t("Fechar %1 janelas", app.windows.length),
                                 iconName: "x", value: { action: "close" } });
                menu.upward = side === "bottom";
                menu.toggle(items, item);
            }
            PopupMenu {
                id: menu
                onChosen: entry => {
                    const app = window.menuApp;
                    const v = entry.value ?? {};
                    if (!app) return;
                    if (v.window) Dock.focusWindow(v.window);
                    else if (v.action === "launch") Dock.launch(app);
                    else if (v.action === "pin") Dock.pin(app.key);
                    else if (v.action === "unpin") Dock.unpin(app.key);
                    else if (v.action === "close") Dock.closeWindows(app);
                }
            }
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
