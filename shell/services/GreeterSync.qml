pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.theme

// Keeps the LOGIN screen looking like your session: the greeter runs as the
// "greeter" user, who can't read your home, so your look is copied to
// /var/lib/qs-greeter (created by greeter/install.sh, owned by you):
//   appearance.json   colors, mode, the look (corners, transparency, border, texture…), font, language, user
//   wallpaper.<ext>   a copy of the wallpaper (readable by anyone)
// The greeter reads them in config/Preferences.qml and theme/ColorScheme.qml.
// Does nothing while that folder isn't there (or isn't writable).
Singleton {
    id: root

    readonly property string dir: Preferences.greeterDir
    property bool ready: false

    // The folder exists and we can write in it? Checked once, at startup: the
    // login screen is optional (greeter/install.sh), and after installing it
    // you log in again anyway — the new shell finds it then.
    Process {
        id: check
        running: !Preferences.greeter
        command: ["test", "-w", root.dir]
        onExited: code => {
            root.ready = code === 0;
            if (root.ready) syncLater.restart();
        }
    }

    // Anything the login screen shows → sync (once things settle)
    readonly property string signature: JSON.stringify([ColorScheme.colors, ColorScheme.settings.mode,
        ColorScheme.wallpaperPath, Preferences.language, Preferences.radius, Preferences.opacity,
        Preferences.look, Preferences.fontFamily, Preferences.fontSize])
    onSignatureChanged: if (ready) syncLater.restart()

    Timer {
        id: syncLater
        interval: 1500
        onTriggered: root.sync()
    }

    FileView {
        id: appearance
        path: root.ready ? root.dir + "/appearance.json" : ""
        blockLoading: true
        printErrors: false
    }

    // Wallpaper copied last time (to copy only when it changes)
    property string copiedWallpaper: ""

    function sync() {
        const wall = ColorScheme.wallpaperPath;
        const ext = (wall.match(/\.(\w+)$/)?.[1] ?? "img").toLowerCase();
        const data = {
            user: Quickshell.env("USER"),
            language: Preferences.language,
            radius: Preferences.radius,
            opacity: Preferences.opacity,
            look: Preferences.lookValues(Preferences),
            font: Preferences.fontFamily,
            fontSize: Preferences.fontSize,
            mode: ColorScheme.settings.mode,
            colors: ColorScheme.colors,
            wallpaper: wall ? `wallpaper.${ext}` : ""
        };
        const text = JSON.stringify(data, null, 2) + "\n";
        if (appearance.text() !== text) appearance.setText(text);

        if (wall && wall !== copiedWallpaper) {
            copiedWallpaper = wall;
            // install -m 644: readable by the greeter even if the original isn't
            Quickshell.execDetached(["sh", "-c", 'rm -f "$1"/wallpaper.*; install -m 644 "$2" "$1/wallpaper.$3"',
                "sh", root.dir, wall, ext]);
        }
    }
}
