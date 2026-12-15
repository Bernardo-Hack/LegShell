pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import Qt.labs.folderlistmodel
import qs.config

// Where the theme colors come from. Theme.qml only reads `colors` from here.
//
// Two sources (settings.source):
//   "palette"   → a JSON file in theme/palettes/ (picked by hand)
//   "wallpaper" → generated from an image by matugen (Material You)
// On top of either one, `overrides` replaces single colors by hand
// (e.g. keep the wallpaper colors but force a red "primary").
//
// Final color = override ?? source ?? fallback
//
// The choices live in ~/.local/state/quickshell/by-shell/<id>/theme.json
// (Quickshell.statePath), which is OUTSIDE the git repo: they're state, not config.
// Change them in the launcher (Configurações → Aparência), with IPC (qs -c legshell ipc call
// theme ...) or by editing the file —
// it is watched, so saving it updates the shell on the spot.
Singleton {
    id: root

    // The color names Theme.colors exposes. "xText" = text/icon ON TOP of "x".
    readonly property var names: [
        "primary", "primaryText", "secondary", "secondaryText",
        "tertiary", "tertiaryText", "error", "errorText",
        "surface", "surfaceText", "surfaceVariant", "surfaceVariantText",
        "outline", "shadow", "hover", "hoverText"
    ]

    // Used only if everything else fails (palette missing, broken JSON...).
    readonly property var fallback: ({
        primary: "#98a0b3", primaryText: "#1c1d22",
        secondary: "#8d8ea5", secondaryText: "#1c1d22",
        tertiary: "#938fa3", tertiaryText: "#1c1d22",
        error: "#fd4663", errorText: "#1c1d22",
        surface: "#1c1e21", surfaceText: "#f2f2f3",
        surfaceVariant: "#2f3137", surfaceVariantText: "#b0b2b5",
        outline: "#656970", shadow: "#1c1e21",
        hover: "#938fa3", hoverText: "#1c1d22"
    })

    // ===== Settings (persistent) =====
    readonly property alias settings: settingsAdapter

    // Read before the first frame (no color "flash"), saved on every change,
    // re-read when edited by hand. (JsonStore ignores our own write's change
    // notice: picking a palette sets palette AND source in a row, and
    // re-reading in between used to undo the second.)
    JsonStore {
        path: Quickshell.statePath("theme.json")

        JsonAdapter {
            id: settingsAdapter

            property string source: "palette"            // "palette" | "wallpaper"
            property string mode: "dark"                 // "dark" | "light"
            property string palette: "Limine Splash"     // file name in theme/palettes/, without .json
            property string wallpaper: ""                // image path (source "wallpaper")
            property string scheme: "scheme-tonal-spot"  // matugen -t (scheme-content, scheme-vibrant...)
            property var overrides: ({})                 // { "primary": "#ff0000", ... }
        }
    }

    // ===== Source 1: palette file =====
    // Format: { "dark": { "mPrimary": ..., "mOnPrimary": ..., "terminal": {...} }, "light": {...} }
    // (the same as Noctalia's palettes, so theirs work here too).
    // Two places:
    //   theme/palettes/<name>.json            the ready ones (in the repo)
    //   ~/.config/legshell/palettes/<name>.json   yours: settings.palette "user:<name>"
    // Yours are made in Configurações → Aparência → Paletas (theme/PaletteEditor.qml),
    // or by dropping a palette file in that folder (Noctalia's work too).
    // A palette that no longer exists (removed, renamed) goes back to the default.
    readonly property string defaultPalette: "Limine Splash"
    readonly property string userPaletteDir: Quickshell.env("HOME") + "/.config/legshell/palettes"
    property var paletteData: null

    function isUserPalette(name: string): bool { return name.startsWith("user:"); }
    // "user:Mine" → "Mine"; a ready one keeps its name
    function paletteLabel(name: string): string { return isUserPalette(name) ? name.slice(5) : name; }
    function palettePath(name: string): string {
        return isUserPalette(name) ? `${userPaletteDir}/${name.slice(5)}.json`
            : Quickshell.shellPath(`theme/palettes/${name}.json`);
    }

    FileView {
        id: paletteFile
        path: root.palettePath(root.settings.palette)
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                root.paletteData = JSON.parse(text());
            } catch (e) {
                console.warn(`ColorScheme: invalid palette "${root.settings.palette}": ${e}`);
                root.paletteData = null;
            }
        }
        onLoadFailed: error => {
            console.warn(`ColorScheme: palette "${root.settings.palette}" not found`);
            root.paletteData = null;
            if (root.settings.palette !== root.defaultPalette)
                root.settings.palette = root.defaultPalette;
        }
    }

    // "mPrimary" → "primary", "mOnPrimary" → "primaryText"
    function fromNoctalia(obj) {
        const out = {};
        for (const key in obj ?? {}) {
            if (!key.startsWith("m")) continue;   // skips "terminal"
            const name = key.slice(1);
            out[name.startsWith("On")
                ? name[2].toLowerCase() + name.slice(3) + "Text"
                : name[0].toLowerCase() + name.slice(1)] = obj[key];
        }
        return out;
    }

    readonly property var paletteColors: fromNoctalia(paletteData?.[settings.mode])

    // Every palette: the ready ones, then yours ("user:<name>")
    FolderListModel {
        id: paletteFolder
        folder: "file://" + Quickshell.shellPath("theme/palettes")   // wants a URL, not a path
        nameFilters: ["*.json"]
        showDirs: false
    }

    // Your folder is created first: the model doesn't notice a folder that
    // appears after it started looking
    property bool userDirReady: false
    Process {
        running: !Preferences.greeter
        command: ["mkdir", "-p", root.userPaletteDir]
        onExited: root.userDirReady = true
    }
    FolderListModel {
        id: userPaletteFolder
        folder: root.userDirReady ? "file://" + root.userPaletteDir : ""
        nameFilters: ["*.json"]
        showDirs: false
        sortField: FolderListModel.Name
    }

    readonly property var userPalettes: {
        const list = [];
        for (let i = 0; i < userPaletteFolder.count; i++)
            list.push("user:" + userPaletteFolder.get(i, "fileBaseName"));
        return list;
    }

    readonly property var palettes: {
        const list = [];
        for (let i = 0; i < paletteFolder.count; i++)
            list.push(paletteFolder.get(i, "fileBaseName"));
        return list.concat(userPalettes);
    }

    // ===== Source 2: wallpaper (matugen) =====
    // matugen gives Material 3 names; this maps them to ours.
    readonly property var m3Names: ({
        primary: "primary", primaryText: "on_primary",
        secondary: "secondary", secondaryText: "on_secondary",
        tertiary: "tertiary", tertiaryText: "on_tertiary",
        error: "error", errorText: "on_error",
        surface: "surface", surfaceText: "on_surface",
        surfaceVariant: "surface_container_high", surfaceVariantText: "on_surface_variant",
        outline: "outline", shadow: "shadow",
        hover: "tertiary", hoverText: "on_tertiary"
    })

    // What the cache must match to be valid: same image + same scheme.
    readonly property string wallpaperKey: `${settings.wallpaper}|${settings.scheme}`

    // Generated colors are cached (both dark and light at once), so a restart
    // or a dark/light switch doesn't need to run matugen again.
    FileView {
        id: cacheFile
        path: Quickshell.cachePath("wallpaper-colors.json")
        blockLoading: true
        // No onAdapterUpdated → writeAdapter() here: that writes once PER property,
        // and on the first run (file not created yet) those overlapping writes
        // lost "light". The matugen handler sets everything, then writes once.

        JsonAdapter {
            id: cache
            property string key: ""
            property var dark: ({})
            property var light: ({})
        }
    }

    readonly property bool wallpaperReady: cache.key === wallpaperKey && settings.wallpaper !== ""
    readonly property var wallpaperColors: wallpaperReady ? cache[settings.mode] : ({})

    property string lastError: ""
    readonly property bool generating: matugen.running

    function generate() {
        if (settings.source !== "wallpaper" || settings.wallpaper === "") return;
        if (matugen.running) {
            // Settings changed mid-run: run again with the new ones when it ends.
            matugen.again = true;
            return;
        }
        matugen.key = wallpaperKey;
        // (matugen is a required package: docs/install.md §1)
        matugen.command = ["matugen", "image", settings.wallpaper,
            "--json", "hex", "--dry-run",
            "-t", settings.scheme,
            "--source-color-index", "0"];   // never ask "which color?" interactively
        matugen.running = true;
    }

    Process {
        id: matugen
        property string key: ""      // what this run was started for
        property bool again: false

        stdout: StdioCollector { id: matugenOut }
        stderr: StdioCollector { id: matugenErr }

        onExited: (code, status) => {
            if (code !== 0) {
                root.lastError = `matugen exited with ${code}: ${matugenErr.text.trim()}`;
                console.warn(`ColorScheme: ${root.lastError}`);
            } else {
                try {
                    const json = JSON.parse(matugenOut.text);
                    cache.dark = root.fromMatugen(json, "dark");
                    cache.light = root.fromMatugen(json, "light");
                    cache.key = key;
                    cacheFile.writeAdapter();
                    root.lastError = "";
                } catch (e) {
                    root.lastError = `could not read matugen's output: ${e}`;
                    console.warn(`ColorScheme: ${root.lastError}`);
                }
            }
            if (again) {
                again = false;
                root.generate();
            }
        }
    }

    // ===== Previews of every matugen style (Configurações → Aparência) =====
    // The colors each style would give the current wallpaper, to show next to
    // its name: { "scheme-content": { dark: {...}, light: {...} }, ... }.
    // Made on demand (the page asks, ensurePreviews) — one matugen run per
    // style, ~0.1 s each — and cached per wallpaper.
    readonly property var schemePreviews: previewCache.key === settings.wallpaper ? previewCache.previews : ({})
    readonly property bool previewing: previewer.running

    FileView {
        id: previewFile
        path: Quickshell.cachePath("matugen-previews.json")
        blockLoading: true
        printErrors: false
        // (written once, by hand, after everything is set: see cacheFile)
        JsonAdapter {
            id: previewCache
            property string key: ""
            property var previews: ({})
        }
    }

    function ensurePreviews() {
        if (settings.wallpaper === "" || previewer.running || previewCache.key === settings.wallpaper) return;
        previewer.forImage = settings.wallpaper;
        // One line per style: "<style><TAB><matugen's JSON on one line>"
        previewer.command = ["sh", "-c",
            'img="$1"; shift; '
            + 'for s in "$@"; do printf "%s\t" "$s"; matugen image "$img" --json hex --dry-run -t "$s" --source-color-index 0 2>/dev/null | tr -d "\n"; echo; done',
            "sh", settings.wallpaper, ...schemes];
        previewer.running = true;
    }

    Process {
        id: previewer
        property string forImage: ""
        stdout: StdioCollector {
            onStreamFinished: {
                const previews = {};
                for (const line of text.split("\n")) {
                    const tab = line.indexOf("\t");
                    if (tab < 0) continue;
                    try {
                        const json = JSON.parse(line.slice(tab + 1));
                        previews[line.slice(0, tab)] = { dark: root.fromMatugen(json, "dark"), light: root.fromMatugen(json, "light") };
                    } catch (e) {}   // that style failed: no preview for it
                }
                previewCache.previews = previews;
                previewCache.key = previewer.forImage;
                previewFile.writeAdapter();
            }
        }
    }

    // matugen's JSON changed shape between versions; accept the known ones:
    //   colors.dark.primary            colors.primary.dark
    //   colors.primary.dark.color      (value as an object)
    function fromMatugen(json, mode) {
        const c = json.colors ?? {};
        const out = {};
        for (const name of names) {
            const m3 = m3Names[name];
            let v = c[mode]?.[m3] ?? c[m3]?.[mode];
            if (v && typeof v === "object") v = v.color ?? v.hex;
            if (typeof v === "string") out[name] = v;
        }
        return out;
    }

    // Changes that may need new colors → (re)generate.
    // Wait a moment so a bunch of changes in a row runs matugen only once.
    Timer {
        id: generateDelay
        interval: 50
        onTriggered: if (!root.wallpaperReady) root.generate()
    }

    Connections {
        target: settingsAdapter
        function onSourceChanged() { generateDelay.restart(); }
        function onWallpaperChanged() { generateDelay.restart(); }
        function onSchemeChanged() { generateDelay.restart(); }
    }

    Component.onCompleted: generateDelay.restart()

    // ===== Result =====
    // While the wallpaper colors aren't ready (generating, or matugen missing),
    // the palette is used — so there's always something sensible on screen.
    readonly property var baseColors: settings.source === "wallpaper" && wallpaperReady
        ? wallpaperColors : paletteColors

    readonly property var colors: Preferences.greeter
        // Login screen: the colors your session synced (config/Preferences.qml)
        ? Object.assign({}, fallback, Preferences.appearance?.colors ?? {})
        : Object.assign({}, fallback, baseColors, settings.overrides)

    // The wallpaper image to show (the login screen gets a copy of yours)
    readonly property string wallpaperPath: Preferences.greeter
        ? (Preferences.appearance?.wallpaper ? `${Preferences.greeterDir}/${Preferences.appearance.wallpaper}` : "")
        : settings.wallpaper

    // ===== Actions (used by the IPC below) =====
    function validColor(value: string): bool {
        return /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(value);
    }

    function setOverride(name: string, value: string): string {
        if (!names.includes(name)) return `unknown color "${name}". Valid: ${names.join(", ")}`;
        if (!validColor(value)) return `invalid color "${value}" (use #rrggbb or #aarrggbb)`;
        // Assign a NEW object: changing a key inside the old one wouldn't notify anyone.
        settings.overrides = Object.assign({}, settings.overrides, { [name]: value });
        return "ok";
    }

    function clearOverride(name: string) {
        const next = Object.assign({}, settings.overrides);
        delete next[name];
        settings.overrides = next;
    }

    function expandHome(path: string): string {
        return path.startsWith("~/") ? Quickshell.env("HOME") + path.slice(1) : path;
    }

    // matugen's color styles (-t)
    readonly property var schemes: [
        "scheme-tonal-spot", "scheme-content", "scheme-expressive", "scheme-fidelity",
        "scheme-fruit-salad", "scheme-monochrome", "scheme-neutral", "scheme-rainbow", "scheme-vibrant"
    ]

    // qs -c legshell ipc call theme <function> [args]
    // Same pattern as every IPC target in the shell: set<Name> / toggle<Name> /
    // reset<Name> / list<Name> / get. Functions that take a value answer "ok"
    // or say what's wrong. (The wallpaper image itself: qs -c legshell ipc call wallpaper set.)
    IpcHandler {
        target: "theme"

        // Colors from a palette (switches the source to "palette"); yours as "user:<name>"
        function setPalette(name: string): string {
            if (root.palettes.length > 0 && !root.palettes.includes(name))
                return `palette "${name}" not found. Available: ${root.palettes.join(", ")}`;
            root.settings.palette = name;
            root.settings.source = "palette";
            return "ok";
        }

        function listPalettes(): string { return root.palettes.join("\n"); }

        // "palette" | "wallpaper" — without changing the chosen palette/image
        function setSource(name: string): string {
            if (name !== "palette" && name !== "wallpaper") return `invalid source "${name}" (palette | wallpaper)`;
            root.settings.source = name;
            return "ok";
        }

        // matugen style: tonal-spot, content, vibrant... ("scheme-" optional)
        function setScheme(name: string): string {
            if (!name.startsWith("scheme-")) name = "scheme-" + name;
            if (!root.schemes.includes(name)) return `invalid scheme "${name}". Valid: ${root.schemes.join(", ")}`;
            root.settings.scheme = name;
            return "ok";
        }

        // "dark" | "light"
        function setMode(name: string): string {
            if (name !== "dark" && name !== "light") return `invalid mode "${name}" (dark | light)`;
            root.settings.mode = name;
            return "ok";
        }

        function toggleMode(): void { root.settings.mode = root.settings.mode === "dark" ? "light" : "dark"; }

        // Force one color by hand, on top of any source:  setColor primary "#ff5555"
        function setColor(name: string, value: string): string { return root.setOverride(name, value); }

        function resetColor(name: string): string {
            if (!root.names.includes(name)) return `unknown color "${name}". Valid: ${root.names.join(", ")}`;
            root.clearOverride(name);
            return "ok";
        }

        function resetColors(): void { root.settings.overrides = {}; }

        // Run matugen again (e.g. the image file changed but kept the same name)
        function regenerate(): void {
            cache.key = "";
            root.generate();
        }

        function get(): string {
            return JSON.stringify({
                source: root.settings.source,
                mode: root.settings.mode,
                palette: root.settings.palette,
                wallpaper: root.settings.wallpaper,
                scheme: root.settings.scheme,
                wallpaperReady: root.wallpaperReady,
                generating: matugen.running,
                error: root.lastError,
                overrides: root.settings.overrides,
                colors: root.colors
            }, null, 2);
        }
    }
}
