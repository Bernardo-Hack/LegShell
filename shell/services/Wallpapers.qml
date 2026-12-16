pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

// The images available as wallpaper: everything under each of
// Preferences.wallpaperDirs (up to 3 folders deep), for the launcher's
// Configurações → Wallpaper page, one section per folder.
// The list is read when asked (refresh()), e.g. when that page opens.
Singleton {
    id: root

    // [{ dir: "/usr/share/wallpapers", images: [{ path: "/usr/share/wallpapers/x/Dimensions.png", name: "Dimensions" }] }]
    // in the order of Preferences.wallpaperDirs (a missing folder has no images)
    property var folders: []
    // All of them together
    readonly property var images: [].concat(...folders.map(f => f.images))
    readonly property bool loading: finder.running

    function refresh() {
        if (finder.running) again = true;
        else finder.running = true;
    }
    property bool again: false

    Process {
        id: finder
        // Each folder starts with a line "\x01<folder>", then its images
        command: ["sh", "-c", "for d in \"$@\"; do printf '\\001%s\\n' \"$d\"; "
            + "find \"$d\" -maxdepth 3 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' \\) 2>/dev/null; done",
            "sh", ...Preferences.wallpaperDirs]
        stdout: StdioCollector {
            onStreamFinished: {
                const folders = [];
                for (const line of text.split("\n").filter(l => l)) {
                    if (line.startsWith("\x01")) folders.push({ dir: line.slice(1), images: [] });
                    else if (folders.length > 0) folders[folders.length - 1].images.push({
                        path: line, name: line.split("/").pop().replace(/\.[^.]+$/, "")
                    });
                }
                for (const f of folders) f.images.sort((a, b) => a.name.localeCompare(b.name));
                root.folders = folders;
            }
        }
        onExited: if (root.again) {
            root.again = false;
            running = true;
        }
    }

    // Folders added or removed → list again
    Connections {
        target: Preferences
        function onWallpaperDirsChanged() { root.refresh(); }
    }
}
