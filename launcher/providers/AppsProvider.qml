import Quickshell
import Quickshell.Io
import QtQuick
import qs.launcher
import qs.config

// "Apps" section: the installed .desktop files. Remembers which ones you open most.
Provider {
    id: root

    key: "apps"
    name: "Apps"
    icon: "layout-grid"
    shortcut: "Super+D"
    maxInAll: 5
    hint: I18n.t("⏎ abrir")
    preview: Component { AppsPreview {} }

    // Visible apps, in alphabetical order (loaded in the background)
    readonly property var apps: DesktopEntries.applications.values
        .filter(a => !a.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))

    // What the search compares against, made ONCE per app list (not on every
    // keystroke): the name, its words and the rest, lowercase and without accents
    readonly property var index: apps.map(app => {
        const name = normalize(app.name);
        return {
            app, name,
            words: name.split(/[\s\-_.]+/),
            extra: normalize([app.genericName, app.comment, app.id, ...app.keywords].join(" "))
        };
    })

    // Higher = more relevant. 0 = no match. (e: an entry of `index`)
    function score(e, query: string): int {
        const name = e.name;
        if (name === query) return 100;
        if (name.startsWith(query)) return 80;
        if (e.words.some(word => word.startsWith(query))) return 60;
        if (name.includes(query)) return 40;
        if (e.extra.includes(query)) return 20;

        // "Fuzzy": the letters appear in order ("ffx" → "FireFoX")
        let i = 0;
        for (const c of name)
            if (c === query[i]) i++;
        return i === query.length ? 10 : 0;
    }

    function search(text: string, limit: int): var {
        const query = normalize(text.trim());
        const used = usage.counts;

        const ranked = index
            .map(e => {
                const app = e.app;
                const match = query ? score(e, query) : 1;
                // usage bonus (up to +20): the apps you open most move up the list
                return { app, match, total: match + Math.min(used[app.id] ?? 0, 20) };
            })
            .filter(r => r.match > 0)
            .sort((a, b) => b.total - a.total || a.app.name.localeCompare(b.app.name));
        // Only the ones shown get an item (looking up the icon isn't free)
        return (limit > 0 ? ranked.slice(0, limit) : ranked)
            .map(r => ({
                key: "app:" + r.app.id,
                title: r.app.name,
                subtitle: r.app.genericName || r.app.comment,
                iconSource: Quickshell.iconPath(r.app.icon, true),
                icon: "app-window", // fallback, if the app has no icon
                app: r.app
            }));
    }

    function activate(item, alt: bool) {
        const app = item.app;

        // Count the usage (new object so the JsonAdapter notices the change)
        const counts = Object.assign({}, usage.counts);
        counts[app.id] = (counts[app.id] ?? 0) + 1;
        usage.counts = counts;

        // "uwsm app": the app becomes a systemd unit (same as your keybinds)
        if (app.runInTerminal)
            Quickshell.execDetached(["uwsm", "app", "--", "kitty", "-e", ...app.command]);
        else
            Quickshell.execDetached(["uwsm", "app", "--", `${app.id}.desktop`]);
    }

    // Usage counts saved to disk (same file as before: the counts carry over)
    FileView {
        path: Quickshell.statePath("launcher.json")
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) writeAdapter();
        }

        JsonAdapter {
            id: usage
            property var counts: ({})
        }
    }
}
