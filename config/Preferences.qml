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

    // Interface language: "pt" (Português do Brasil) or "en" (English). See I18n.qml.
    readonly property string language: adapter.language

    // Corner radius in px for the "large" corners (panels, launcher, bar).
    // The smaller ones and the pills follow it (see Theme.radius).
    readonly property int radius: adapter.radius
    readonly property int maxRadius: 24

    // Folder the Configurações → Wallpaper page lists images from (searched
    // a few levels deep). The wallpaper itself is in theme/ColorScheme.qml.
    readonly property string wallpaperDir: adapter.wallpaperDir

    // (Future: transparency of the bar/panels goes here, e.g. "opacity".)

    function setLanguage(code: string) {
        if (I18n.languages.some(l => l.code === code)) adapter.language = code;
    }

    function setWallpaperDir(path: string) {
        if (path.startsWith("~/")) path = Quickshell.env("HOME") + path.slice(1);
        if (path.startsWith("/")) adapter.wallpaperDir = path.replace(/\/+$/, "");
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
        }
    }

    // qs ipc call preferences language en | radius 8 | wallpaperDir ~/Imagens | get
    IpcHandler {
        target: "preferences"

        function language(code: string): void { root.setLanguage(code); }
        function radius(px: int): void { root.setRadius(px); }
        function wallpaperDir(path: string): void { root.setWallpaperDir(path); }
        function get(): string { return `language: ${root.language}, radius: ${root.radius}px, wallpaperDir: ${root.wallpaperDir}`; }
    }
}
