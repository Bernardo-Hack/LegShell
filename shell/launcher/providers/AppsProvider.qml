import Quickshell
import Quickshell.Io
import QtQuick
import qs.launcher
import qs.config
import qs.services

Provider {
    id: root

    key: "apps"
    name: "Apps"
    icon: "layout-grid"
    shortcut: "Super+D"
    maxInAll: 5
    hint: I18n.t("⏎ abrir")
    preview: Component { AppsPreview {} }

    readonly property var apps: DesktopEntries.applications.values
        .filter(a => !a.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))

    readonly property var index: apps.map(app => {
        const name = normalize(app.name);
        return {
            app, name,
            words: name.split(/[\s\-_.]+/),
            extra: normalize([app.genericName, app.comment, app.id, ...app.keywords].join(" "))
        };
    })

    function score(e, query: string): int {
        const name = e.name;
        if (name === query) return 100;
        if (name.startsWith(query)) return 80;
        if (e.words.some(word => word.startsWith(query))) return 60;
        if (name.includes(query)) return 40;
        if (e.extra.includes(query)) return 20;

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
                return { app, match, total: match + Math.min(used[app.id] ?? 0, 20) };
            })
            .filter(r => r.match > 0)
            .sort((a, b) => b.total - a.total || a.app.name.localeCompare(b.app.name));
        return (limit > 0 ? ranked.slice(0, limit) : ranked)
            .map(r => ({
                key: "app:" + r.app.id,
                title: r.app.name,
                subtitle: r.app.genericName || r.app.comment,
                iconSource: Quickshell.iconPath(r.app.icon, true),
                icon: "app-window",
                app: r.app
            }));
    }

    function activate(item, alt: bool) {
        const app = item.app;

        const counts = Object.assign({}, usage.counts);
        counts[app.id] = (counts[app.id] ?? 0) + 1;
        usage.counts = counts;

        Run.desktop(app);
    }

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
