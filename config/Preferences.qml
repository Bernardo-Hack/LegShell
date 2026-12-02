pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// The shell's own preferences (changed in the launcher's Configurações section).
// Theme colors and wallpaper live in theme/ColorScheme.qml; this file holds the rest.
//
// This module (qs.config) imports nothing from the shell, so both qs.theme and
// qs.services can use it without import cycles.
//
// Saved in ~/.local/state/quickshell/by-shell/<id>/preferences.json (watched:
// editing it by hand also works).
Singleton {
    id: root

    // ===== Login screen mode (greeter.qml) =====
    // The greeter runs as the "greeter" user, who can't read your home: it gets
    // your look from greeterDir/appearance.json instead, which your session
    // keeps up to date (services/GreeterSync.qml). Read-only there.
    readonly property bool greeter: Quickshell.env("QS_GREETER") === "1"
    readonly property string greeterDir: Quickshell.env("QS_GREETER_DIR") || "/var/lib/qs-greeter"

    FileView {
        id: appearanceFile
        path: root.greeter ? root.greeterDir + "/appearance.json" : ""
        blockLoading: true
        printErrors: false
    }
    // { user, language, radius, opacity, mode, colors: {...}, wallpaper: "file name" }
    readonly property var appearance: {
        if (!greeter) return null;
        try { return JSON.parse(appearanceFile.text()); } catch (e) { return {}; }
    }

    // Interface language: "pt" (Português do Brasil) or "en" (English). See I18n.qml.
    readonly property string language: appearance?.language ?? adapter.language

    // Corner radius in px for the "large" corners (panels, launcher, bar).
    // The smaller ones and the pills follow it (see Theme.radius).
    readonly property int radius: appearance?.radius ?? adapter.radius
    readonly property int maxRadius: 24

    // Folder the Configurações → Wallpaper page lists images from (searched
    // a few levels deep). The wallpaper itself is in theme/ColorScheme.qml.
    readonly property string wallpaperDir: adapter.wallpaperDir

    // Opacity of the bar and panel backgrounds: 1 = solid, minOpacity = most
    // see-through. Applied through Theme.colors.panel. (Text and icons stay solid.)
    readonly property real opacity: appearance?.opacity ?? adapter.opacity
    readonly property real minOpacity: 0.3

    // Font of the text in the bar and panels (Theme.font.family). The icons are
    // a font of their own (Lucide) and don't change.
    readonly property string defaultFont: "Noto Sans Mono"
    readonly property string fontFamily: {
        const wanted = appearance?.font || adapter.fontFamily;
        // Not installed (anymore)? Back to the default
        return wanted && Qt.fontFamilies().includes(wanted) ? wanted : defaultFont;
    }

    // Fonts worth offering: the installed families, without the 200+ Noto
    // variants for other scripts (Noto Sans Arabic, Thai...) and the icon/symbol fonts.
    function fonts(): var {
        const icons = /awesome|icomoon|octicons|powerline|emoji|symbol|lucide|tabler|material|codicon|weather|pomodoro|math|\bicons?\b/i;
        return Qt.fontFamilies()
            .filter(f => !f.startsWith("Noto ") || /^Noto (Sans|Serif)( Mono| Display)?$/.test(f))
            .filter(f => !icons.test(f))
            .filter(f => !["Monospace", "Sans Serif", "Serif", "Sans"].includes(f))   // fontconfig aliases
            .filter((f, i, all) => all.indexOf(f) === i)
            .sort((a, b) => a.localeCompare(b));
    }

    // Text size: the "normal" size in px (Theme.font.size.normal); small and
    // large follow it (±2). The bar, the launcher's rows and tabs grow with it.
    readonly property int fontSize: appearance?.fontSize ?? adapter.fontSize
    readonly property int defaultFontSize: 12
    readonly property int minFontSize: 10
    readonly property int maxFontSize: 16

    function setFontSize(px: real) {
        adapter.fontSize = Math.round(Math.max(minFontSize, Math.min(maxFontSize, px)));
    }

    // "" or the default = back to the default
    function setFont(name: string): bool {
        if (!name || name === defaultFont) { adapter.fontFamily = ""; return true; }
        if (!Qt.fontFamilies().includes(name)) return false;
        adapter.fontFamily = name;
        return true;
    }

    // Inactivity (services/Idle.qml turns these into hypridle's config):
    // minutes without input until the session locks / the screens turn off /
    // the PC suspends. 0 = never.
    readonly property int idleLock: adapter.idleLock
    readonly property int idleScreenOff: adapter.idleScreenOff
    readonly property int idleSuspend: adapter.idleSuspend

    function setIdle(name: string, minutes: int): bool {
        const prop = ({ lock: "idleLock", screenOff: "idleScreenOff", suspend: "idleSuspend" })[name];
        if (!prop || minutes < 0 || minutes > 24 * 60) return false;
        adapter[prop] = Math.round(minutes);
        return true;
    }

    // Where the panels sit on screen (Configurações → Posição):
    //   bar            "top" | "bottom"
    //   notifications  "top-left" | "top-center" | "top-right" | "bottom-left" | "bottom-center" | "bottom-right" | "custom"
    //   osd            "top" | "center" | "bottom" | "custom"
    // "custom" = the panel's top-left corner at customPosition(panel), in px from
    // the monitor's top-left (set by dragging it: panels/PlacementEditor.qml).
    readonly property var positionOptions: ({
        bar: ["top", "bottom"],
        notifications: ["top-left", "top-center", "top-right", "bottom-left", "bottom-center", "bottom-right", "custom"],
        osd: ["top", "center", "bottom", "custom"]
    })
    readonly property string barPosition: adapter.barPosition
    readonly property string notificationPosition: adapter.notificationPosition
    readonly property string osdPosition: adapter.osdPosition

    function setPosition(panel: string, value: string): bool {
        const prop = ({ bar: "barPosition", notifications: "notificationPosition", osd: "osdPosition" })[panel];
        if (!prop || !positionOptions[panel].includes(value)) return false;
        if (value === "custom" && !customPosition(panel)) return false;   // never placed yet
        adapter[prop] = value;
        return true;
    }

    // { x, y } of a panel's custom place, or null if it was never set
    function customPosition(panel: string): var {
        const p = ({ notifications: [adapter.notificationX, adapter.notificationY],
                     osd: [adapter.osdX, adapter.osdY] })[panel];
        return p && p[0] >= 0 && p[1] >= 0 ? { x: p[0], y: p[1] } : null;
    }

    // "bottom-left", or "custom (812, 40)"
    function positionText(panel: string): string {
        const value = panel === "osd" ? osdPosition : notificationPosition;
        const c = customPosition(panel);
        return value === "custom" && c ? `custom (${c.x}, ${c.y})` : value;
    }

    // Saves the custom place AND switches the panel to it
    function setCustomPosition(panel: string, x: int, y: int): bool {
        if (!["notifications", "osd"].includes(panel) || x < 0 || y < 0 || x > 16384 || y > 16384) return false;
        // All three set here (not via setPosition, which checks the place exists)
        const prefix = panel === "notifications" ? "notification" : "osd";
        adapter[prefix + "X"] = Math.round(x);
        adapter[prefix + "Y"] = Math.round(y);
        adapter[panel === "notifications" ? "notificationPosition" : "osdPosition"] = "custom";
        return true;
    }

    function setLanguage(code: string) {
        if (I18n.languages.some(l => l.code === code)) adapter.language = code;
    }

    function setWallpaperDir(path: string) {
        if (path.startsWith("~/")) path = Quickshell.env("HOME") + path.slice(1);
        if (path.startsWith("/")) adapter.wallpaperDir = path.replace(/\/+$/, "");
    }

    function setOpacity(value: real) {
        adapter.opacity = Math.round(Math.max(minOpacity, Math.min(1, value)) * 100) / 100;
    }

    function setRadius(px: real) {
        adapter.radius = Math.round(Math.max(0, Math.min(maxRadius, px)));
    }

    // Each change writes the file, and the file is watched (so editing it by hand
    // works). Re-reading right after OUR OWN write could load a half-way state
    // and undo the next changes — setCustomPosition sets three in a row and lost
    // values that way — so changes within a moment of our last write are ours.
    property real lastWrite: 0

    FileView {
        path: Quickshell.statePath("preferences.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: if (Date.now() - root.lastWrite > 1000) reload()
        onAdapterUpdated: {
            root.lastWrite = Date.now();
            writeAdapter();
        }
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) writeAdapter();
        }

        JsonAdapter {
            id: adapter
            property string language: "pt"
            property int radius: 12
            property string wallpaperDir: "/usr/share/wallpapers"
            property real opacity: 1
            property string fontFamily: ""   // "" = defaultFont
            property int fontSize: 12
            property int idleLock: 10        // minutes, 0 = never
            property int idleScreenOff: 15
            property int idleSuspend: 0
            property string barPosition: "top"
            property string notificationPosition: "bottom-left"
            property string osdPosition: "bottom"
            property int notificationX: -1   // custom place (-1 = never set)
            property int notificationY: -1
            property int osdX: -1
            property int osdY: -1
        }
    }

    // qs ipc call preferences setLanguage en | setRadius 8 | setTransparency 20 | setFont "Open Sans"
    //                         | resetFont | listFonts | setFontSize 14 | setWallpaperDir ~/Imagens
    //                         | setPosition notifications top-right | setCustomPosition osd 800 120 | get
    IpcHandler {
        target: "preferences"

        function setLanguage(code: string): string {
            if (!I18n.languages.some(l => l.code === code))
                return `unknown language "${code}". Valid: ${I18n.languages.map(l => l.code).join(", ")}`;
            root.setLanguage(code);
            return "ok";
        }
        function setRadius(px: int): string {
            if (px < 0 || px > root.maxRadius) return `radius must be 0–${root.maxRadius} px`;
            root.setRadius(px);
            return "ok";
        }
        // Transparency in % (0 = solid, 70 = the most)
        function setTransparency(percent: int): string {
            const max = Math.round((1 - root.minOpacity) * 100);
            if (percent < 0 || percent > max) return `transparency must be 0–${max} %`;
            root.setOpacity(1 - percent / 100);
            return "ok";
        }
        function setWallpaperDir(path: string): string {
            const full = path.startsWith("~/") ? Quickshell.env("HOME") + path.slice(1) : path;
            if (!full.startsWith("/")) return `use an absolute path or ~/... (got "${path}")`;
            root.setWallpaperDir(full);
            return "ok";
        }
        // Font family name, as listFonts shows it (quotes if it has spaces)
        function setFont(name: string): string {
            if (!root.setFont(name)) return `font "${name}" not installed (see: qs ipc call preferences listFonts)`;
            return "ok";
        }
        function resetFont(): void { root.setFont(""); }
        // The "normal" text size, in px (small/large follow it)
        function setFontSize(px: int): string {
            if (px < root.minFontSize || px > root.maxFontSize) return `font size must be ${root.minFontSize}–${root.maxFontSize} px`;
            root.setFontSize(px);
            return "ok";
        }
        // Panel: bar | notifications | osd (the valid places are in the error)
        function setPosition(panel: string, value: string): string {
            if (!root.positionOptions[panel]) return `unknown panel "${panel}". Valid: ${Object.keys(root.positionOptions).join(", ")}`;
            if (value === "custom" && !root.customPosition(panel)) return `${panel} has no custom position yet (setCustomPosition, or drag it: qs ipc call placement edit ${panel})`;
            if (!root.setPosition(panel, value)) return `invalid position for ${panel}. Valid: ${root.positionOptions[panel].join(", ")}`;
            return "ok";
        }
        // Top-left corner of the panel, in px from the monitor's top-left
        function setCustomPosition(panel: string, x: int, y: int): string {
            if (!["notifications", "osd"].includes(panel)) return `only notifications and osd have a custom position`;
            if (!root.setCustomPosition(panel, x, y)) return `x and y must be 0–16384`;
            return "ok";
        }
        function listFonts(): string {
            return root.fonts().map(f => (f === root.fontFamily ? "* " : "  ") + f).join("\n");
        }
        function get(): string {
            return `language: ${root.language}, radius: ${root.radius}px, transparency: ${Math.round((1 - root.opacity) * 100)}%, font: ${root.fontFamily} ${root.fontSize}px, wallpaperDir: ${root.wallpaperDir}, bar: ${root.barPosition}, notifications: ${root.positionText("notifications")}, osd: ${root.positionText("osd")}`;
        }
    }
}
