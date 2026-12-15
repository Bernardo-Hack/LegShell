import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.config
import qs.theme
import qs.services

// The dock's apps (services/Dock.qml) in a row or a column: the pinned ones,
// a separator, the open ones. Used by the dock (panels/DockPanel.qml) and by a
// merged bar (bar/Bar.qml).
//
//   click          opens the app / focuses its window / the next of its windows
//   middle click   a new window
//   right click    menu: its windows, new window, pin / unpin, close
//   drag           a pinned app to another place among the pinned ones
//
//   DockApps {
//       side: "bottom"     // the screen edge it stands against
//       iconSize: 32
//       cell: 48           // each app's square
//   }
//
// Its size is its content's (implicitWidth / implicitHeight). The name hints go
// through the Tooltip service: the window holding it shows them.
Item {
    id: root

    // The screen edge it stands against: "bottom" | "top" | "left" | "right".
    // A column at left / right; each app's window line on that side; the menu
    // opens away from it.
    property string side: "bottom"
    readonly property bool vertical: side === "left" || side === "right"

    property int iconSize: 32
    property int cell: iconSize + Theme.spacing.md * 2
    readonly property int separatorSize: Theme.spacing.md * 2 + 1

    readonly property var pinnedApps: Dock.apps.filter(a => a.pinned)
    readonly property var openApps: Dock.apps.filter(a => !a.pinned)
    readonly property bool hasSeparator: pinnedApps.length > 0 && openApps.length > 0
    readonly property int length: Dock.apps.length * cell + (hasSeparator ? separatorSize : 0)

    // Its menu open or an app being dragged (the dock stays shown meanwhile)
    readonly property bool busy: menu.visible || dragKey !== ""

    implicitWidth: vertical ? cell : length
    implicitHeight: vertical ? length : cell

    // ===== Dragging a pinned app =====
    // While dragging, a line marks where it will go (the icons don't move: the
    // one being dragged must keep its mouse)
    property string dragKey: ""
    property int dragTo: -1          // insertion point among the pinned: 0..count
    function placeAt(pos: real): int {
        return Math.max(0, Math.min(pinnedApps.length, Math.round(pos / cell)));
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

    // The icons are kept by key: an app's icon stays the same item while its
    // windows come and go (no hover / tooltip lost on each event)
    readonly property var appByKey: {
        const map = {};
        for (const a of Dock.apps) map[a.key] = a;
        return map;
    }

    Flow {
        anchors.fill: parent
        flow: root.vertical ? Flow.TopToBottom : Flow.LeftToRight

        Repeater {
            model: ScriptModel { values: Dock.apps.map(a => a.key) }

            Item {
                id: slot

                required property string modelData
                required property int index
                readonly property var app: root.appByKey[modelData] ?? null
                readonly property bool separatorBefore: root.hasSeparator && index === root.pinnedApps.length
                readonly property int extra: separatorBefore ? root.separatorSize : 0
                readonly property bool dragged: root.dragKey !== "" && root.dragKey === modelData
                readonly property string source: app ? Quickshell.iconPath(app.iconName, true) : ""

                width: root.cell + (root.vertical ? 0 : extra)
                height: root.cell + (root.vertical ? extra : 0)

                Rectangle {
                    visible: slot.separatorBefore
                    color: Qt.alpha(Theme.colors.outline, 0.6)
                    x: Theme.spacing.md
                    y: Theme.spacing.md
                    width: root.vertical ? root.cell - Theme.spacing.md * 2 : 1
                    height: root.vertical ? 1 : root.cell - Theme.spacing.md * 2
                }

                Item {
                    id: tile
                    x: root.vertical ? 0 : slot.extra
                    y: root.vertical ? slot.extra : 0
                    width: root.cell
                    height: root.cell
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
                        implicitSize: root.iconSize
                        source: slot.source
                        visible: slot.source !== ""
                        scale: mouse.pressed && !slot.dragged ? 0.92 : 1
                        Behavior on scale { Anim { duration: Theme.anim.fast } }
                    }
                    Icon {
                        anchors.centerIn: parent
                        visible: slot.source === ""
                        name: "app-window"
                        size: Math.round(root.iconSize * 0.7)
                        color: Theme.colors.surfaceVariantText
                    }

                    // Open windows: a line along the screen's side, split in one
                    // part per window (up to 6). Focused app: in the accent color,
                    // its focused window's part (the first) solid, the others faded
                    Item {
                        id: windowLine
                        readonly property int count: Math.min(6, slot.app?.windows.length ?? 0)
                        readonly property int gap: 2
                        readonly property real length: root.cell - Theme.spacing.md * 2
                        readonly property real part: count > 0 ? (length - gap * (count - 1)) / count : 0
                        visible: count > 0
                        width: root.vertical ? 3 : length
                        height: root.vertical ? length : 3
                        x: root.side === "left" ? 1 : root.side === "right" ? parent.width - width - 1 : (parent.width - width) / 2
                        y: root.side === "top" ? 1 : root.side === "bottom" ? parent.height - height - 1 : (parent.height - height) / 2

                        Repeater {
                            model: windowLine.count
                            Rectangle {
                                required property int index
                                readonly property real at: index * (windowLine.part + windowLine.gap)
                                x: root.vertical ? 0 : at
                                y: root.vertical ? at : 0
                                width: root.vertical ? 3 : windowLine.part
                                height: root.vertical ? windowLine.part : 3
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
                            if (root.dragKey === "" && Math.hypot(event.x - pressedAt.x, event.y - pressedAt.y) < 8) return;
                            if (root.dragKey === "") Tooltip.hide(null);
                            root.dragKey = slot.modelData;
                            const p = mapToItem(root, event.x, event.y);
                            root.dragTo = root.placeAt(root.vertical ? p.y : p.x);
                        }
                        onReleased: root.endDrag(true)
                        onCanceled: root.endDrag(false)
                        onClicked: event => {
                            if (!slot.app || root.dragKey !== "") return;
                            if (event.button === Qt.RightButton) root.openMenu(slot.app, tile);
                            else if (event.button === Qt.MiddleButton) Dock.launch(slot.app);
                            else Dock.activate(slot.app);
                        }
                        onContainsMouseChanged: {
                            if (containsMouse && root.dragKey === "") Tooltip.show(tile, slot.app?.name ?? "");
                            else Tooltip.hide(tile);
                        }
                    }
                }
            }
        }
    }

    // Where the dragged app would go
    Rectangle {
        visible: root.dragKey !== "" && root.dragTo >= 0
        color: Theme.colors.primary
        radius: 1
        readonly property real at: root.dragTo * root.cell
        x: root.vertical ? Theme.spacing.md : at - 1
        y: root.vertical ? at - 1 : Theme.spacing.md
        width: root.vertical ? root.cell - Theme.spacing.md * 2 : 2
        height: root.vertical ? 2 : root.cell - Theme.spacing.md * 2
    }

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
        menu.toggle(items, item);
    }
    PopupMenu {
        id: menu
        upward: root.side === "bottom"
        sideways: root.side === "left" ? "right" : root.side === "right" ? "left" : ""
        onChosen: entry => {
            const app = root.menuApp;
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
