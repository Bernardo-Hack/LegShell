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

    FileView {
        path: Quickshell.statePath("preferences.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) writeAdapter();
        }

        JsonAdapter {
            id: adapter
            property string language: "pt"
            property int radius: 12
            property string wallpaperDir: "/usr/share/wallpapers"
            property real opacity: 1
        }
    }

    // qs ipc call preferences setLanguage en | setRadius 8 | setTransparency 20 | setWallpaperDir ~/Imagens | get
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
        function get(): string {
            return `language: ${root.language}, radius: ${root.radius}px, transparency: ${Math.round((1 - root.opacity) * 100)}%, wallpaperDir: ${root.wallpaperDir}`;
        }
    }
}
