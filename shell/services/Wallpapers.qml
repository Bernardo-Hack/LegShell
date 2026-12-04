pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

// The images available as wallpaper: everything under Preferences.wallpaperDir
// (up to 3 folders deep), for the launcher's Configurações → Wallpaper page.
// The list is read when asked (refresh()), e.g. when that page opens.
Singleton {
    id: root

    // [{ path: "/usr/share/wallpapers/x/Dimensions.png", name: "Dimensions" }]
    property var images: []
    readonly property bool loading: finder.running

    function refresh() {
        if (!finder.running) finder.running = true;
    }

    Process {
        id: finder
        command: ["find", Preferences.wallpaperDir, "-maxdepth", "3", "-type", "f",
            "(", "-iname", "*.png", "-o", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.webp", ")"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.images = text.split("\n").filter(p => p)
                    .map(path => ({ path, name: path.split("/").pop().replace(/\.[^.]+$/, "") }))
                    .sort((a, b) => a.name.localeCompare(b.name));
            }
        }
    }

    // Another folder → list again
    Connections {
        target: Preferences
        function onWallpaperDirChanged() { root.refresh(); }
    }
}
