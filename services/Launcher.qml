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
        MediaProvider {}
    ]

    function show(filterIndex: int) {
        filter = filterIndex;
        open = true;
    }

    // Opens straight into a section by its identifier ("apps", "clipboard"...),
    // regardless of its position in the list.
    function showSection(key: string) {
        const i = providers.findIndex(p => p.key === key);
        show(i >= 0 ? i + 1 : 0); // not found → opens on All
    }

    // Opens on the section; if the launcher is already open ON IT, closes (toggle buttons/shortcuts).
    function toggleSection(key: string) {
        const i = providers.findIndex(p => p.key === key);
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

    // ←/→: moves to the neighboring section (All → Apps → Clipboard → All...)
    function cycleFilter(step: int) {
        const total = providers.length + 1; // +1 because of "All"
        filter = (filter + step + total) % total;
    }

    // ===== Results =====
    // "Flattened" list for the ListView: in All mode, each section comes with a
    // header (header: true) followed by its items.
    function results(text: string): var {
        const list = [];
        providers.forEach((provider, i) => {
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

    function activate(item, alt: bool) {
        if (!item || item.header) return;
        const keepOpen = providers[item.providerIndex].activate(item, alt) === true;
        if (!keepOpen) close();
    }

    function adjust(item, step: int) {
        if (item && !item.header) providers[item.providerIndex].adjust(item, step);
    }

    function navigate(item, step: int) {
        if (item && !item.header) providers[item.providerIndex].navigate(item, step);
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
        if (!item || item.header) return false;
        return providers[item.providerIndex].remove(item);
    }

    // ===== Hyprland submap =====
    // While the launcher is open, Hyprland enters the "qs-launcher" submap (defined in
    // your binds.lua), which only has the tabs' keys: that way the rest of the
    // keyboard (Super+arrows...) reaches the launcher instead of Hyprland.
    onOpenChanged: {
        // Re-reads the clipboard history on every open (cliphist.service records it)
        if (open) Clipboard.refresh();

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
