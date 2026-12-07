import Quickshell
import QtQuick

// Base for a launcher section (Apps, Clipboard, ...).
//
// To create a new section:
//   1. create launcher/providers/MySection.qml starting with "Provider { ... }"
//   2. fill in key (fixed identifier), name/icon and override search() and activate()
//   3. add it to the "providers" list in services/Launcher.qml (its order = the tabs' order)
//   4. optional: a key in binds.lua (qs -c legshell ipc call launcher toggleSection <key>) + "shortcut" below
//
// Scope (not QtObject) because a provider can have children: FileView, Process...
Scope {
    // Fixed internal identifier (e.g. "clipboard"). Shortcuts and IPC find the
    // section by it, so you can rename "name" and reorder freely.
    property string key

    property string name   // name shown on the tab
    property string icon   // Lucide icon for the tab
    // Key that opens this tab, as written on it (e.g. "Super+V"). Only a label:
    // the key itself lives in binds.lua — keep both the same.
    property string shortcut: ""

    // How many items show in "All" mode (with the section filter, all of them show)
    property int maxInAll: 5

    // false = no tab (e.g. the calculator, which only shows up in "All")
    property bool inTabs: true
    // Shares a tab with other providers ("system" = Hardware + Configurações,
    // "paste" = Clipboard + Emojis: see Launcher.tabInfo). "" = a tab of its own.
    property string tab: ""
    // Typing this first in "All" searches only this provider, all its items
    // (Arquivos: "/relatorio", Atalhos: "?volume"; "?" alone lists them all)
    property string prefix: ""
    // true = its items come first in "All" (the calculator's result)
    property bool top: false

    // true = in "All" mode, only shows up once something is typed
    // (sections that would just be noise on the empty launcher, like Settings)
    property bool allNeedsQuery: false

    // Preview panel (optional). The component receives "property var entry"
    // with the selected item.
    property Component preview: null
    // Bar above the list while this section's tab is open (filters: the
    // Notificações one). It gets "property var provider"; hidden while its
    // "wanted" is false.
    property Component listBar: null
    // A key pressed while this section's tab is open, before the launcher's
    // own: true = used (Notificações: Ctrl+G / Ctrl+F)
    function handleKey(event): bool { return false; }

    // Key hint for this section (shown in the footer).
    // An item can bring its own with "hint" (e.g. a slider: "←→ adjust").
    property string hint: "⏎ open"

    // Returns the list of items matching the search. Each item is an object:
    //   { key, title, subtitle?, icon? (Lucide), iconSource? (image), ...extras }
    // "key" must be unique and stable: it's how the list knows it's "the same" item.
    // limit: how many will be shown (-1 = all) — a provider may stop building
    // items after that (the launcher cuts the list there anyway).
    function search(query: string, limit: int): var { return []; }

    // What happens on Enter. alt = Shift held.
    // Return true to keep the launcher OPEN afterwards (toggles, settings...);
    // anything else (or nothing) closes it.
    function activate(item, alt: bool) { return false; }

    // ←/→ on the selected item (step = -1 or +1), e.g. Mídia: ±10 s.
    function adjust(item, step: int) {}

    // ⇧↑/⇧↓ on the selected item (step = -1 or +1), e.g. Mídia: previous/next track.
    function navigate(item, step: int) {}

    // Sections whose items have a PAGE of controls the cursor walks into
    // (see PagedProvider). With a page, ↑/↓ inside it call navigate(), ←/→ call
    // adjust() when canAdjust() says so, and ⏎ / ⌦ act on the page's control.
    function hasPage(item): bool { return false; }
    function enterPage(item) {}
    function canAdjust(item, step: int): bool { return false; }

    // Delete: removes the selected item. Returns false if the section doesn't allow it.
    function remove(item): bool { return false; }

    // Ctrl+P: pins / unpins the selected item (Clipboard). false = not here.
    function pin(item): bool { return false; }

    // Shift+Delete (pressed TWICE within 3 s — it can't be undone): removes
    // everything in the section. Set canRemoveAll in sections that support it.
    property bool canRemoveAll: false
    function removeAll() {}

    // Search helper: lowercase and without accents ("Configurações" → "configuracoes")
    function normalize(text: string): string {
        return (text ?? "").normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();
    }
}
