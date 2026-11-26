pragma Singleton

import Quickshell
import QtQuick
import qs.launcher
import qs.launcher.providers

// Spotlight-style launcher: several sections ("providers") in a single search.
//   Super+1 = All (everything together)   Super+2, Super+3... = a single section
Singleton {
    id: root

    property bool open: false

    // 0 = All; N = only providers[N - 1]
    property int filter: 0

    // ===== Sections =====
    // The ORDER here sets the tab number: the 1st section is tab 2 (Super+2), the 2nd is
    // tab 3... (tab 1 is always All).
    // New section = one file in launcher/providers/ + one line here.
    readonly property list<Provider> providers: [
        AppsProvider {},
        ClipboardProvider {},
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

    // Picks the filter (0 = All, N = providers[N - 1]); repeating the same one goes back to All.
    function toggleFilter(n: int) {
        if (n < 0 || n > providers.length) return;
        filter = (filter === n) ? 0 : n;
    }

    // Super+1..9 → tab 1..9. Tabs are numbered from 1:
    //   1 = All (filter 0), 2 = first section (filter 1), 3 = second...
    function selectTab(number: int) {
        toggleFilter(number - 1);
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
    // your binds.lua), which has almost no binds: that way Super+1/Super+2 reach
    // us instead of switching monitors.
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
