pragma Singleton

import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import qs.config

// What the dock (panels/DockPanel.qml) shows, and what its icons do.
//
//   apps   the pinned apps (Preferences.dockPinned, in their order), then the
//          other apps with windows open, in the order they were opened. One
//          entry per app: its windows are grouped by their desktop entry
//          (DesktopEntries.heuristicLookup(class)), or by class when there's none.
//
// The windows come from "hyprctl clients -j" (+ "monitors -j", for each
// monitor's visible workspaces), read again on Hyprland's window/workspace
// events — and every 2 s while a floating window is in view, since moving or
// resizing one sends no event. covered() tells a dock whether a window is in
// its way (Preferences.dockHide "windows").
Singleton {
    id: root

    // ===== The windows =====
    // [{ address, appId, title, workspace (id), floating, fullscreen, x, y, w, h, focus (0 = focused) }]
    property var windows: []
    // { "DP-3": [workspace ids in view: the active one, and the open special one] }
    property var visibleWorkspaces: ({})
    // { "DP-3": [left, top, right, bottom] }: the space other panels (the bar)
    // keep for themselves on each monitor — the dock sits inside the rest
    property var reserved: ({})

    function refresh() { readLater.restart(); }

    Timer {
        id: readLater
        interval: 60
        onTriggered: if (!reader.running) reader.running = true
    }

    readonly property var events: ["openwindow", "closewindow", "movewindowv2", "changefloatingmode",
        "fullscreen", "workspacev2", "activespecialv2", "focusedmonv2", "activewindowv2", "moveworkspacev2",
        "monitoraddedv2", "monitorremovedv2", "configreloaded"]
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (root.events.includes(event.name)) root.refresh();
        }
    }

    // A floating window in view can move without an event
    Timer {
        interval: 2000
        repeat: true
        running: root.dockOn && root.windows.some(w => w.floating && root.inView(w))
        onTriggered: root.refresh()
    }

    readonly property bool dockOn: Preferences.dockEnabled && !Preferences.greeter
    Component.onCompleted: refresh()

    Process {
        id: reader
        command: ["sh", "-c", "printf '{\"clients\":'; hyprctl clients -j; printf ',\"monitors\":'; hyprctl monitors -j; printf '}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                let data;
                try {
                    data = JSON.parse(text);
                } catch (e) {
                    return;
                }
                const visible = {}, reserved = {};
                for (const m of data.monitors ?? []) {
                    visible[m.name] = [m.activeWorkspace?.id, m.specialWorkspace?.id].filter(id => id);
                    reserved[m.name] = m.reserved ?? [0, 0, 0, 0];
                }
                root.visibleWorkspaces = visible;
                root.reserved = reserved;
                root.windows = (data.clients ?? [])
                    .filter(c => c.mapped && !c.hidden && c.class)
                    .map(c => ({
                        address: c.address,
                        appId: c.class,
                        title: c.title,
                        workspace: c.workspace?.id ?? 0,
                        floating: c.floating,
                        fullscreen: c.fullscreen > 0,
                        x: c.at[0], y: c.at[1], w: c.size[0], h: c.size[1],
                        focus: c.focusHistoryID
                    }));
            }
        }
    }

    function inView(w): bool {
        for (const name in visibleWorkspaces)
            if (visibleWorkspaces[name].includes(w.workspace)) return true;
        return false;
    }

    // Is a window in view on this monitor touching `rect` (global coordinates,
    // like Hyprland's), or is one there fullscreen?
    function covered(screenName: string, rect: rect): bool {
        const ids = visibleWorkspaces[screenName] ?? [];
        return windows.some(w => ids.includes(w.workspace) && (w.fullscreen
            || (w.x < rect.x + rect.width && w.x + w.w > rect.x && w.y < rect.y + rect.height && w.y + w.h > rect.y)));
    }

    // ===== The apps =====
    // The desktop entry for a window's class (cached: the lookup isn't free)
    property var entryCache: ({})
    function entryFor(appId: string): var {
        if (!(appId in entryCache)) entryCache[appId] = DesktopEntries.heuristicLookup(appId) ?? null;
        return entryCache[appId];
    }
    // New apps installed: look again
    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { root.entryCache = {}; }
    }

    // [{ key, entry, appId, name, iconName, pinned, windows: [...], focused }]
    // windows: most recently focused first
    readonly property var apps: {
        const byKey = {};
        const order = [];
        for (const w of windows) {
            const entry = entryFor(w.appId);
            const key = entry ? entry.id : "class:" + w.appId;
            if (!byKey[key]) {
                byKey[key] = { key, entry, appId: w.appId, windows: [] };
                order.push(key);
            }
            byKey[key].windows.push(w);
        }
        const list = [];
        for (const id of Preferences.dockPinned) {
            const entry = byKey[id]?.entry ?? DesktopEntries.byId(id);
            if (!entry) continue;   // uninstalled: stays saved, not shown
            list.push(Object.assign(byKey[id] ?? { key: id, entry, appId: id, windows: [] }, { pinned: true }));
        }
        for (const key of order)
            if (!Preferences.dockPinned.includes(key)) list.push(Object.assign(byKey[key], { pinned: false }));
        for (const app of list) {
            app.windows.sort((a, b) => a.focus - b.focus);
            app.focused = app.windows.some(w => w.focus === 0);
            app.name = app.entry?.name || app.appId;
            app.iconName = app.entry?.icon || app.appId;
        }
        return list;
    }

    // ===== What the icons do =====
    // Click: no window → opens the app; a window → focuses it (switching to its
    // workspace); the app already focused → the next of its windows (the one
    // used longest ago: clicking again goes through all of them)
    function activate(app) {
        if (app.windows.length === 0) return launch(app);
        const target = app.focused ? app.windows[app.windows.length - 1] : app.windows[0];
        focusWindow(target.address);
    }

    function launch(app) {
        if (app.entry) Run.desktop(app.entry);
    }

    // Hyprland's own "focus this window" (a Wayland activate request would be
    // ignored: see services/Windows.qml)
    function focusWindow(address: string) {
        if (/^0x[0-9a-f]+$/.test(address))
            Hyprland.dispatch(`hl.dsp.focus({ window = "address:${address}" })`);
    }

    // Asks the app to close its windows (as their own close button would:
    // unsaved work still gets its "save?" question)
    function closeWindows(app) {
        for (const w of app.windows) {
            const top = Hyprland.toplevels.values.find(t => "0x" + t.address === w.address || t.address === w.address);
            top?.wayland?.close();
        }
    }

    // ===== Pinning =====
    function isPinned(id: string): bool { return Preferences.dockPinned.includes(id); }
    function pin(id: string): bool {
        if (!id || id.startsWith("class:") || isPinned(id)) return false;
        return Preferences.setDockPinned(Preferences.dockPinned.concat([id]));
    }
    function unpin(id: string): bool {
        if (!isPinned(id)) return false;
        return Preferences.setDockPinned(Preferences.dockPinned.filter(p => p !== id));
    }
    // Puts a pinned app at `index` among the pinned ones
    function movePin(id: string, index: int): bool {
        if (!isPinned(id)) return false;
        const list = Preferences.dockPinned.filter(p => p !== id);
        list.splice(Math.max(0, Math.min(index, list.length)), 0, id);
        return Preferences.setDockPinned(list);
    }

    // qs -c legshell ipc call dock toggle | pin firefox | unpin firefox | list
    //                         | set position left | set hide never | set size large
    IpcHandler {
        target: "dock"

        function toggle(): void { Preferences.setDock("enabled", !Preferences.dockEnabled); }
        // key: position | hide | size (the valid values are in the error)
        function set(key: string, value: string): string {
            const valid = Preferences.dockOptions[key];
            if (!valid) return `unknown setting "${key}". Valid: ${Object.keys(Preferences.dockOptions).join(", ")}`;
            if (!Preferences.setDock(key, value)) return `${key} must be one of ${valid.join(", ")}`;
            return "ok";
        }
        // A desktop entry id (the .desktop file's name without .desktop)
        function pin(id: string): string {
            if (!DesktopEntries.byId(id)) return `no app "${id}" (its .desktop file's name, without .desktop)`;
            return root.pin(id) ? "ok" : `"${id}" is already pinned`;
        }
        function unpin(id: string): string {
            return root.unpin(id) ? "ok" : `"${id}" isn't pinned. Pinned: ${Preferences.dockPinned.join(", ") || "none"}`;
        }
        function list(): string {
            return root.apps.map(a => `${a.pinned ? "*" : " "} ${a.key}  (${a.windows.length} window${a.windows.length === 1 ? "" : "s"})`).join("\n");
        }
    }
}
