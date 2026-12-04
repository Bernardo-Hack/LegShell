import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.launcher
import "../Binds.js" as Binds

// "Atalhos" section: Hyprland's keyboard shortcuts, read from binds.lua (and
// the names in variables.lua) by launcher/Binds.js, with what each one does.
// Type to search by key ("super tab"), action ("volume") or group.
// Re-read by itself when binds.lua changes.
Provider {
    id: root

    key: "shortcuts"
    name: I18n.t("Atalhos")
    icon: "keyboard"
    maxInAll: 3
    allNeedsQuery: true
    // No tab: in "All" (the best 3), or all of them after "?" ("?volume", "?" alone)
    inTabs: false
    prefix: "?"
    hint: I18n.t("lidos dos binds do Hyprland (legshell/ e user/)")

    // LegShell's Hyprland config (hypr/hyprland.lua): its binds, then yours;
    // your variables, then LegShell's defaults for the missing ones
    readonly property string hyprDir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/hypr"

    FileView {
        id: bindsFile
        path: root.hyprDir + "/legshell/binds.lua"
        blockLoading: true   // a few KB: read right away
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.reparse()
    }
    FileView {
        id: userBindsFile
        path: root.hyprDir + "/user/binds.lua"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.reparse()
    }
    FileView {
        id: userVarsFile
        path: root.hyprDir + "/user/variables.lua"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.reparse()
    }
    FileView {
        id: varsFile
        path: root.hyprDir + "/legshell/variables.lua"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.reparse()
    }

    // (text() is a function, not a property a binding could follow: parsed
    // again whenever either file (re)loads)
    property var binds: []
    Component.onCompleted: reparse()
    function reparse() {
        const text = bindsFile.text();
        if (!text) return;
        try {
            // + what the search compares against, made once per read of the file
            binds = Binds.parse(text + "\n" + userBindsFile.text(), userVarsFile.text() + "\n" + varsFile.text())
                .map(b => Object.assign(b, { hay: normalize([b.keys, b.action, b.group, b.section].join(" ")) }));
        } catch (e) {
            console.warn("Atalhos: couldn't read binds.lua:", e);
        }
    }

    // "WINDOW MANAGEMENT" → "Window management"
    function nice(s: string): string {
        return s ? s.charAt(0).toUpperCase() + s.slice(1).toLowerCase() : "";
    }

    function search(text: string): var {
        const words = normalize(text.trim()).split(/\s+/).filter(w => w);
        return binds
            .map((b, i) => ({ b, i }))
            .filter(x => words.every(w => x.b.hay.includes(w)))
            .map(x => ({
                key: `shortcut:${x.i}:${x.b.keys}`,
                title: x.b.action,
                subtitle: [x.b.keys, x.b.group || root.nice(x.b.section)].filter(s => s).join("   ·   "),
                icon: "keyboard"
            }));
    }

    // Nothing to run: it's a reference (the launcher stays open)
    function activate(item, alt: bool) { return true; }
}
