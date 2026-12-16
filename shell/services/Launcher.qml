pragma Singleton

import Quickshell
import QtQuick
import qs.config
import qs.launcher
import qs.launcher.providers

// Spotlight-style launcher: several sections ("providers") in a single search.
// Super+Space (hypr/legshell/shell.lua) calls toggle(): opens on All, or closes
// from any tab. Each other tab has a key there (Super+V = Clipboard...): it
// opens the launcher on that tab, switches to it, or closes if already there.
Singleton {
    id: root

    property bool open: false

    // The launcher's size when its preference is 0 ("default"): it depends on
    // the text size, so AppLauncher reports it here (the placement editor
    // needs it). These are the values at the default 12px text.
    property int defaultWidth: 1040
    property int defaultHeight: 590

    // 0 = All; N = only tabs[N - 1]
    property int filter: 0

    // The key that opens "All" (shown on its tab; must match binds.lua)
    readonly property string allShortcut: "Super+Space"

    // ===== Sections =====
    // The ORDER here is the tabs' order (All always comes first).
    // New section = one file in launcher/providers/ + one line here (+ a key in binds.lua).
    readonly property list<Provider> providers: [
        AppsProvider {},
        ClipboardProvider {},     // ┐ Colar
        EmojiProvider {},         // ┘
        MediaProvider {},         // ┐ Mídia
        AppVolumeProvider {},     // ┘
        NotificationsProvider {},
        HardwareProvider {},      // ┐ Sistema
        SettingsProvider {},      // ┘
        ShortcutsProvider {},
        FilesProvider {},
        CommandsProvider {},
        // Without a tab (always last: see Provider.inTabs)
        CalcProvider {}
    ]
    // ===== Tabs =====
    // Providers with the same `tab` share one, with a header for each part:
    readonly property var tabInfo: ({
        system: { name: I18n.t("Sistema"), icon: "monitor-cog", shortcut: "Super+X" },
        paste: { name: I18n.t("Colar"), icon: "clipboard-paste", shortcut: "Super+V" },
        media: { name: I18n.t("Mídia"), icon: "music", shortcut: "Super+A" }
    })
    // [{ key, name, icon, shortcut, providers: [indexes in providers] }], in the
    // providers' order (a shared tab sits where its first provider is)
    readonly property var tabs: {
        const list = [];
        providers.forEach((p, i) => {
            if (!p.inTabs) return;
            const key = p.tab || p.key;
            const existing = list.find(t => t.key === key);
            if (existing) return existing.providers.push(i);
            const info = p.tab ? tabInfo[p.tab] : { name: p.name, icon: p.icon, shortcut: p.shortcut };
            list.push(Object.assign({ key, providers: [i] }, info));
        });
        return list;
    }
    // Index in tabs of a provider's tab (-1 = it has none)
    function tabOf(providerIndex: int): int {
        return tabs.findIndex(t => t.providers.includes(providerIndex));
    }
    // The first provider of the current tab (null on All)
    readonly property var tabProvider: filter > 0 ? providers[tabs[filter - 1]?.providers[0]] ?? null : null

    function show(filterIndex: int) {
        filter = filterIndex;
        open = true;
    }

    // Opens straight into a section by its identifier ("apps", "clipboard"...),
    // regardless of its position in the list. In a shared tab, the cursor
    // goes to that provider's part (Super+Z → Sistema, on Configurações).
    function showSection(key: string) {
        const i = providers.findIndex(p => p.key === key);
        const t = i >= 0 ? tabOf(i) : -1;
        if (t < 0) return show(0);   // not found → opens on All
        const shared = tabs[t].providers.length > 1;
        // Picked up by AppLauncher when it puts the cursor at the top
        pendingProvider = shared ? i : -1;
        // Already showing this tab: nothing will reset the cursor, jump now
        if (open && filter === t + 1 && shared) {
            pendingProvider = -1;
            jumpTo(i);
        }
        show(t + 1);
    }

    // Opens on the section; if the launcher is already open ON IT, closes
    // (toggle buttons/shortcuts). In a shared tab, "on it" = the cursor is in
    // that provider's part, or in a part without a key of its own (Super+A on
    // Volume dos apps closes too).
    function toggleSection(key: string) {
        const i = providers.findIndex(p => p.key === key);
        const t = i >= 0 ? tabOf(i) : -1;
        // "all" — or anything unknown — is the All tab
        const here = open && (t < 0 ? filter === 0
            : filter === t + 1 && (tabs[t].providers.length === 1 || currentProviderIndex === i
                                   || (providers[currentProviderIndex]?.shortcut ?? "") === ""));
        if (here) close();
        else showSection(key);
    }

    // A shared tab's part to put the cursor on (-1 = the top), and the jump
    // when the tab is already on screen. AppLauncher does both.
    property int pendingProvider: -1
    signal jumpTo(int providerIndex)

    // Opens on a section with ONE of its items selected, so its page shows on
    // the right (the bar's network icon → Sistema, on Rede). itemKey is the
    // item's key ("settings:network"). AppLauncher picks pendingItem up, or
    // gets jumpToItem when the tab is already on screen.
    property string pendingItem: ""
    signal jumpToItem(string key)
    function showItem(sectionKey: string, itemKey: string) {
        const i = providers.findIndex(p => p.key === sectionKey);
        const t = i >= 0 ? tabOf(i) : -1;
        if (open && filter === t + 1) return jumpToItem(itemKey);
        pendingItem = itemKey;
        show(t + 1);
    }
    // The same, but closes when that item is already the selected one
    // (click the icon again to close)
    function toggleItem(sectionKey: string, itemKey: string) {
        if (open && currentKey === itemKey) close();
        else showItem(sectionKey, itemKey);
    }
    // The selected item's key (AppLauncher keeps it up to date)
    property string currentKey: ""
    // The selected item's provider (AppLauncher keeps it up to date)
    property int currentProviderIndex: -1

    function toggle() {
        if (open) close();
        else show(0);
    }

    function close() {
        open = false;
    }

    // ⇧←/⇧→: moves to the neighboring section (All → Apps → Clipboard → All...)
    function cycleFilter(step: int) {
        const total = tabs.length + 1; // +1 because of "All"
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
    // What's typed in the search field (AppLauncher keeps it up to date)
    property string text: ""

    // Each provider's items for the current text and tab, as a binding OF ITS
    // OWN (slots below): when one provider's data changes (a notification's "X
    // min ago", the network rate on Sistema, an app's volume), only that
    // provider searches again; `results` just joins the lists.
    function itemsFor(i: int): var {
        const provider = providers[i];
        // "/…" / "?…" in All: only the provider with that prefix, all its items
        const prefixed = filter === 0 ? providers.findIndex(p => p.prefix && text.startsWith(p.prefix)) : -1;
        const tab = filter > 0 ? tabs[filter - 1] : null;
        if (tab && !tab.providers.includes(i)) return [];
        if (prefixed >= 0 && i !== prefixed) return [];
        // In All without a prefix: only the first maxInAll, and some only once
        // something is typed (maxInAll 0 = only with its prefix, e.g. commands)
        const inAll = filter === 0 && prefixed < 0;
        if (inAll && (provider.maxInAll === 0 || (provider.allNeedsQuery && text.trim() === ""))) return [];
        // (no trimStart in QML's JavaScript)
        const query = prefixed >= 0 ? text.slice(provider.prefix.length).replace(/^\s+/, "") : text;
        const limit = inAll ? provider.maxInAll : -1;
        let items = provider.search(query, limit);
        if (limit > 0) items = items.slice(0, limit);
        return items.map(item => Object.assign({ header: false, providerIndex: i }, item));
    }

    Instantiator {
        id: slots
        model: root.providers.length
        delegate: QtObject {
            required property int index
            readonly property var items: root.open ? root.itemsFor(index) : []
        }
    }

    // "Flattened" list for the ListView: each part (in All, or a shared tab)
    // comes with a header (header: true) followed by its items.
    // The "top" ones first (the calculator's result), then the list's order
    // (ties by position: QML's sort isn't stable, Configurações could come before Hardware)
    readonly property var order: providers.map((p, i) => i).sort((a, b) => (providers[b].top ? 1 : 0) - (providers[a].top ? 1 : 0) || a - b)
    readonly property var results: {
        const list = [];
        const tab = filter > 0 ? tabs[filter - 1] : null;
        const headers = filter === 0 || (tab?.providers.length ?? 0) > 1;
        void slots.count;   // (objectAt isn't tracked: re-run once the slots exist)
        for (const i of order) {
            const items = slots.objectAt(i)?.items ?? [];
            if (items.length === 0) continue;
            const provider = providers[i];
            if (headers)
                list.push({ key: "header:" + provider.name, header: true, title: provider.name, icon: provider.icon, providerIndex: i });
            for (const item of items) list.push(item);
        }
        return list;
    }

    // ⏎ on an item with a page (cursor on the list) = go into the page
    // A menu (components/PopupMenu, e.g. a page's select) open over the
    // launcher: while it's open, the launcher's keys go to it.
    property var menu: null

    // A page's text field (an "input" row) done editing: the search field
    // takes the keyboard back (panels/AppLauncher.qml)
    signal focusSearch()

    function activate(item, alt: bool) {
        if (!item || item.header) return;
        if (!inPage && enterPage(item)) return;
        const keepOpen = providers[item.providerIndex].activate(item, alt) === true;
        if (!keepOpen) close();
    }

    function adjust(item, step: int) {
        if (actsOn(item)) providers[item.providerIndex].adjust(item, step);
    }
    // The mouse wheel over a result row, where its provider has a level for it
    // (canWheel: an app's volume, a player's volume), one step per notch
    function canWheel(item): bool {
        const p = item && !item.header ? providers[item.providerIndex] : null;
        return p?.canWheel(item) ?? false;
    }
    function wheelAdjust(item, step: int) {
        if (canWheel(item)) providers[item.providerIndex].wheel(item, step);
    }
    // Only on the page: does ←/→ adjust the control the cursor is on?
    function canAdjust(item, step: int): bool {
        return inPage && actsOn(item) && providers[item.providerIndex].canAdjust(item, step);
    }

    function navigate(item, step: int) {
        if (actsOn(item)) providers[item.providerIndex].navigate(item, step);
    }

    // Shift+Delete in the current section (the launcher asks for it twice first)
    function canRemoveAll(item): bool {
        const provider = item && !item.header ? providers[item.providerIndex] : tabProvider;
        return provider?.canRemoveAll ?? false;
    }
    function removeAll(item) {
        const provider = item && !item.header ? providers[item.providerIndex] : tabProvider;
        if (provider?.canRemoveAll) provider.removeAll();
    }

    function remove(item): bool {
        if (!actsOn(item)) return false;
        return providers[item.providerIndex].remove(item);
    }

    // Ctrl+P (Clipboard: pin / unpin)
    function pin(item): bool {
        if (!actsOn(item)) return false;
        return providers[item.providerIndex].pin(item);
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
