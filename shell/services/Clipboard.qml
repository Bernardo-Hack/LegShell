pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

// Clipboard history, stored by cliphist (~/.cache/cliphist/db).
//
// The history is RECORDED by cliphist.service (systemd, outside the shell):
//   wl-paste --watch cliphist store
// So the history keeps being recorded even while the shell is stopped/restarting.
// (systemctl --user enable --now cliphist.service)
//
// Here we only READ it and act on it:
//   cliphist list     → lists the history (newest first)
//   cliphist decode N → returns the full content of item N
//
// The list is re-read when the launcher opens (services/Launcher.qml), which is
// when it shows up on screen.
Singleton {
    id: root

    // [{ id: "12", text: "preview (up to 100 chars)", isImage: false, info: "" }]
    property var entries: []

    // ===== List =====
    // Several changes in a row → a single read (waits for 150ms of "silence").
    Timer {
        id: refreshDelay
        interval: 150
        onTriggered: root.refresh()
    }

    function refresh() {
        if (!lister.running) lister.running = true;
    }

    Process {
        id: lister
        running: true
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.entries = text.split("\n").filter(l => l.includes("\t")).map(line => {
                    const tab = line.indexOf("\t");
                    const preview = line.slice(tab + 1);
                    // Images show up as "[[ binary data 1.2 MiB png 1920x1080 ]]"
                    const img = preview.match(/^\[\[ binary data (.*) \]\]$/);
                    return {
                        id: line.slice(0, tab),
                        text: img ? "" : preview,
                        isImage: img !== null,
                        info: img ? img[1] : "",
                        // What the launcher searches: lowercase, no accents (made
                        // once here, not for every entry on every keystroke)
                        searchKey: img ? "" : root.normalize(preview)
                    };
                });
            }
        }
    }

    // "Ação" → "acao" (same as Provider.normalize)
    function normalize(text: string): string {
        return (text ?? "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
    }

    // ===== Actions =====
    // The id comes from cliphist itself, but we check it's only digits before
    // putting it in a shell command.
    function valid(id: string): bool {
        return /^\d+$/.test(id);
    }

    // wl-copy keeps running in the background to "hold" the copied content.
    // If it were born inside the shell's service, it would die when the shell
    // restarted (systemd kills the whole process group) and the clipboard
    // would be empty. "systemd-run --scope" gives it its own group (~3ms).
    readonly property var ownScope: ["systemd-run", "--user", "--scope", "--quiet", "--collect", "--"]

    function copy(id: string) {
        if (!valid(id)) return;
        Quickshell.execDetached([...ownScope, "sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", id]);
    }

    // Copies and sends Ctrl+V to the window that had focus (Ctrl+Shift+V in terminals).
    // The sleep gives the launcher time to close and focus to return to the window.
    function paste(id: string) {
        if (!valid(id)) return;
        Quickshell.execDetached([...ownScope, "sh", "-c", 'cliphist decode "$1" | wl-copy && sleep 0.3 && hyprctl eval "$2"', "sh", id, pasteLua]);
    }

    // Any text (e.g. an emoji): copy it, or copy it and paste it into the window
    function copyText(text: string) {
        Quickshell.execDetached([...ownScope, "wl-copy", "--", text]);
    }
    function pasteText(text: string) {
        Quickshell.execDetached([...ownScope, "sh", "-c", 'wl-copy -- "$1" && sleep 0.3 && hyprctl eval "$2"', "sh", text, pasteLua]);
    }

    // Lua for Hyprland: Ctrl+V on the focused window (Ctrl+Shift+V in terminals)
    readonly property string pasteLua: `
        local w = hl.get_active_window()
        local c = string.lower(w and w.class or "")
        local terms = { "kitty", "alacritty", "foot", "wezterm", "ghostty", "konsole", "terminal" }
        local isTerm = false
        for _, t in ipairs(terms) do if string.find(c, t, 1, true) then isTerm = true end end
        hl.dispatch(hl.dsp.send_shortcut({ mods = isTerm and "CTRL SHIFT" or "CTRL", key = "V" }))`

    function remove(id: string) {
        if (!valid(id)) return;
        // "cliphist delete" reads lines in the "list" format (id<TAB>preview)
        Quickshell.execDetached(["sh", "-c", 'printf "%s\\t\\n" "$1" | cliphist delete', "sh", id]);
        // The image preview's decoded copy (ClipboardPreview: <cache>/clipboard/<id>.<ext>)
        Quickshell.execDetached(["sh", "-c", 'rm -f "$1"/"$2".*', "sh", Quickshell.cachePath("clipboard"), id]);
        entries = entries.filter(e => e.id !== id); // disappears from the screen right away
        refreshDelay.restart();
    }

    // Deletes the WHOLE history. Also the image previews' cache: after a wipe
    // cliphist may hand out the same ids again, and an old cached picture would
    // show up for a new entry.
    function clear() {
        Quickshell.execDetached(["sh", "-c", 'cliphist wipe; rm -rf "$1"', "sh", Quickshell.cachePath("clipboard")]);
        entries = [];
    }

    // ===== Pinned items =====
    // Kept by the shell itself, apart from cliphist: a copy of the content in
    // <state>/pins/<pin id>.<ext> plus this list. Wiping the history (or
    // cliphist dropping old entries) doesn't touch them.
    // [{ id: "1733150000000", text: "preview", isImage, info, ext }]
    readonly property var pins: pinsAdapter.pins
    readonly property string pinsDir: Quickshell.statePath("pins")

    JsonStore {
        path: Quickshell.statePath("clipboard-pins.json")
        JsonAdapter {
            id: pinsAdapter
            property var pins: []
        }
    }

    function pinFile(pin): string { return `${pinsDir}/${pin.id}.${pin.ext}`; }

    // A history entry → pinned (its content copied out of cliphist first)
    function pin(entry) {
        // One at a time: a second Ctrl+P while a big image is still being copied
        // out would overwrite the first one's details (and never run)
        if (!entry || !valid(entry.id) || pinner.running) return;
        const id = String(Date.now());
        const ext = entry.isImage
            ? (entry.info.split(" ").find(w => /^(png|jpe?g|gif|webp|bmp)$/.test(w)) ?? "png")
            : "txt";
        const pinned = { id, text: entry.text, isImage: entry.isImage, info: entry.info, ext };
        pinner.pending = pinned;
        pinner.command = ["sh", "-c", 'mkdir -p "$1" && cliphist decode "$2" > "$1/$3.$4"', "sh", pinsDir, entry.id, id, ext];
        pinner.running = true;
    }
    Process {
        id: pinner
        property var pending: null
        onExited: code => {
            if (code === 0 && pending) pinsAdapter.pins = [pending].concat(pinsAdapter.pins);
            pending = null;
        }
    }

    function unpin(pinId: string) {
        const pin = pins.find(p => p.id === pinId);
        if (!pin) return;
        Quickshell.execDetached(["rm", "-f", pinFile(pin)]);
        pinsAdapter.pins = pins.filter(p => p.id !== pinId);
    }

    // Is this history entry already pinned? (same text; images: never matched)
    function isPinned(entry): bool {
        return !!entry && !entry.isImage && pins.some(p => !p.isImage && p.text === entry.text);
    }

    // Copy / paste a pinned item (images with their type, so apps take them as pictures)
    function copyPin(pin) {
        const type = pin.isImage ? "image/" + pin.ext.replace("jpg", "jpeg") : "text/plain";
        Quickshell.execDetached([...ownScope, "sh", "-c", 'wl-copy --type "$2" < "$1"', "sh", pinFile(pin), type]);
    }
    function pastePin(pin) {
        const type = pin.isImage ? "image/" + pin.ext.replace("jpg", "jpeg") : "text/plain";
        Quickshell.execDetached([...ownScope, "sh", "-c", 'wl-copy --type "$2" < "$1" && sleep 0.3 && hyprctl eval "$3"',
                                 "sh", pinFile(pin), type, pasteLua]);
    }

    // qs -c legshell ipc call clipboard remove <id> | clear | list
    IpcHandler {
        target: "clipboard"

        function remove(id: string): string {
            if (!root.valid(id)) return `invalid id "${id}" (a number from: qs -c legshell ipc call clipboard list)`;
            root.remove(id);
            return "ok";
        }
        // Deletes the WHOLE history (cliphist wipe)
        function clear(): void { root.clear(); }
        // "id<TAB>preview", newest first (same as cliphist list)
        function list(): string { return root.entries.map(e => `${e.id}\t${e.isImage ? "[image " + e.info + "]" : e.text}`).join("\n"); }
    }
}
