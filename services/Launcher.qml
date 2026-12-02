pragma Singleton

import Quickshell
import QtQuick
import qs.launcher
import qs.launcher.providers

// Spotlight-style launcher: several sections ("providers") in a single search.
// Each tab has a key in binds.lua (Super+Space = All, Super+V = Clipboard...):
// it opens the launcher on that tab, switches to it, or closes if already there.
Singleton {
    id: root

    property bool open: false

    // The launcher's size when its preference is 0 ("default"): it depends on
    // the text size, so AppLauncher reports it here (the placement editor
    // needs it). These are the values at the default 12px text.
    property int defaultWidth: 1040
    property int defaultHeight: 590

    // 0 = All; N = only providers[N - 1]
    property int filter: 0

    // The key that opens "All" (shown on its tab; must match binds.lua)
    readonly property string allShortcut: "Super+Space"

    // ===== Sections =====
    // The ORDER here is the tabs' order (All always comes first).
    // New section = one file in launcher/providers/ + one line here (+ a key in binds.lua).
    readonly property list<Provider> providers: [
        AppsProvider {},
        ClipboardProvider {},
        EmojiProvider {},
        NotificationsProvider {},
        HardwareProvider {},
        SettingsProvider {},
        MediaProvider {},
        ShortcutsProvider {},
        // Without a tab (always last: see Provider.inTabs)
        CalcProvider {}
    ]
    // The providers that have a tab (the first N of the list)
    readonly property var tabProviders: providers.filter(p => p.inTabs)

    function show(filterIndex: int) {
        filter = filterIndex;
        open = true;
    }

    // Opens straight into a section by its identifier ("apps", "clipboard"...),
    // regardless of its position in the list.
    function showSection(key: string) {
        const i = providers.findIndex(p => p.key === key && p.inTabs);
        show(i >= 0 ? i + 1 : 0); // not found → opens on All
    }

    // Opens on the section; if the launcher is already open ON IT, closes (toggle buttons/shortcuts).
    function toggleSection(key: string) {
        const i = providers.findIndex(p => p.key === key && p.inTabs);
        if (open && filter === i + 1) close();
        else showSection(key);
    }

    function toggle() {
        if (open) close();
        else show(0);
    }

    function close() {
        open = false;
    }

    // ⇧←/⇧→: moves to the neighboring section (All → Apps → Clipboard → All...)
    function cycleFilter(step: int) {
        const total = tabProviders.length + 1; // +1 because of "All"
        filter = (filter + step + total) % total;
    }

    // ===== The cursor =====
    // There's ONE cursor. It's on the list (left), or — in sections with pages
    // (Hardware, Configurações) — on a control of the selected item's page (right):
    //   list → page: → or ⏎ (or the mouse over the page)
    //   page → list: ← (on a control that doesn't adjust), esc, or the mouse over the list
    // Picking another item, typing or switching tabs puts it back on the list.
    property bool inPage: false
    onFilterChanged: inPage = false

    // The item has a page with controls to walk through
    function hasPage(item): bool {
        return !!item && !item.header && providers[item.providerIndex].hasPage(item);
    }
    function enterPage(item): bool {
        if (!hasPage(item)) return false;
        providers[item.providerIndex].enterPage(item);
        inPage = true;
        return true;
    }
    function leavePage() {
        inPage = false;
    }

    // The section's keys act on the item itself when the cursor is on the list,
    // and on the page's control when it's on the page — never on a control the
    // cursor isn't on (e.g. ⌦ on a Hardware category doesn't forget a Wi-Fi network).
    function actsOn(item): bool {
        return !!item && !item.header && hasPage(item) === inPage;
    }

    // Mouse: only REAL movement moves the cursor. When the content changes
    // under a still pointer (switched tab, typed, a page grew), Qt also reports
    // a "move" to whatever ended up under it — but the position in the window
    // is the same, so this returns false.
    property var lastMouse: null
    function pointerMoved(item: Item, x: real, y: real): bool {
        const p = item.mapToItem(null, x, y);
        const last = lastMouse;
        lastMouse = p;
        return last !== null && (p.x !== last.x || p.y !== last.y);
    }

    // ===== Results =====
    // "Flattened" list for the ListView: in All mode, each section comes with a
    // header (header: true) followed by its items.
    function results(text: string): var {
        const list = [];
        // The "top" ones first (the calculator's result), then the list's order
        const order = providers.map((p, i) => i).sort((a, b) => (providers[b].top ? 1 : 0) - (providers[a].top ? 1 : 0));
        order.forEach(i => {
            const provider = providers[i];
            if (filter !== 0 && filter !== i + 1) return;

            if (filter === 0 && provider.allNeedsQuery && text.trim() === "") return;
            let items = provider.search(text);
            if (filter === 0) items = items.slice(0, provider.maxInAll);
            if (items.length === 0) return;

            if (filter === 0)
                list.push({ key: "header:" + provider.name, header: true, title: provider.name, icon: provider.icon, providerIndex: i });

            for (const item of items)
                list.push(Object.assign({ header: false, providerIndex: i }, item));
        });
        return list;
    }

    // ⏎ on an item with a page (cursor on the list) = go into the page
    // A menu (components/PopupMenu, e.g. a page's select) open over the
    // launcher: while it's open, the launcher's keys go to it.
    property var menu: null

    function activate(item, alt: bool) {
        if (!item || item.header) return;
        if (!inPage && enterPage(item)) return;
        const keepOpen = providers[item.providerIndex].activate(item, alt) === true;
        if (!keepOpen) close();
    }

    function adjust(item, step: int) {
        if (actsOn(item)) providers[item.providerIndex].adjust(item, step);
    }
    // Only on the page: does ←/→ adjust the control the cursor is on?
    function canAdjust(item): bool {
        return inPage && actsOn(item) && providers[item.providerIndex].canAdjust(item);
    }

    function navigate(item, step: int) {
        if (actsOn(item)) providers[item.providerIndex].navigate(item, step);
    }

    // Shift+Delete in the current section (the launcher asks for it twice first)
    function canRemoveAll(item): bool {
        const provider = item && !item.header ? providers[item.providerIndex]
                       : filter > 0 ? providers[filter - 1] : null;
        return provider?.canRemoveAll ?? false;
    }
    function removeAll(item) {
        const provider = item && !item.header ? providers[item.providerIndex]
                       : filter > 0 ? providers[filter - 1] : null;
        if (provider?.canRemoveAll) provider.removeAll();
    }

    function remove(item): bool {
        if (!actsOn(item)) return false;
        return providers[item.providerIndex].remove(item);
    }

    // ===== Hyprland submap =====
    // While the launcher is open, Hyprland enters the "qs-launcher" submap (defined in
    // your binds.lua), which only has the tabs' keys: that way the rest of the
    // keyboard (Super+arrows...) reaches the launcher instead of Hyprland.
    onOpenChanged: {
        // Re-reads the clipboard history on every open (cliphist.service records it)
        if (open) Clipboard.refresh();
        inPage = false;
        lastMouse = null;

        const submap = open ? "qs-launcher" : "reset";
        Quickshell.execDetached(["hyprctl", "eval", `hl.dispatch(hl.dsp.submap("${submap}"))`]);
    }

    // Safety net: if the shell restarted with the launcher open, Hyprland would be
    // stuck in the submap (without your binds). On startup, leave it if that's the case.
    Component.onCompleted: {
        Quickshell.execDetached(["hyprctl", "eval",
            'if hl.get_current_submap() == "qs-launcher" then hl.dispatch(hl.dsp.submap("reset")) end']);
    }
}
