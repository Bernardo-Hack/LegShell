import Quickshell
import Quickshell.Io
import QtQuick
import qs.launcher

// Seção "Apps": os .desktop instalados. Lembra quais você mais abre.
Provider {
    id: root

    key: "apps"
    name: "Apps"
    icon: "layout-grid"
    maxInAll: 5
    hint: "⏎ open"
    preview: Component { AppsPreview {} }

    // Apps visíveis, em ordem alfabética (carregam em segundo plano)
    readonly property var apps: DesktopEntries.applications.values
        .filter(a => !a.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))

    // Quanto maior, mais relevante. 0 = não combina.
    function score(app, query: string): int {
        const name = normalize(app.name);
        if (name === query) return 100;
        if (name.startsWith(query)) return 80;
        if (name.split(/[\s\-_.]+/).some(word => word.startsWith(query))) return 60;
        if (name.includes(query)) return 40;

        const extra = normalize([app.genericName, app.comment, app.id, ...app.keywords].join(" "));
        if (extra.includes(query)) return 20;

        // "Fuzzy": as letras aparecem em ordem ("ffx" → "FireFoX")
        let i = 0;
        for (const c of name)
            if (c === query[i]) i++;
        return i === query.length ? 10 : 0;
    }

    function search(text: string): var {
        const query = normalize(text.trim());
        const used = usage.counts;

        return apps
            .map(app => {
                const match = query ? score(app, query) : 1;
                // bônus por uso (até +20): os apps que você mais abre sobem na lista
                return { app, match, total: match + Math.min(used[app.id] ?? 0, 20) };
            })
            .filter(r => r.match > 0)
            .sort((a, b) => b.total - a.total || a.app.name.localeCompare(b.app.name))
            .map(r => ({
                key: "app:" + r.app.id,
                title: r.app.name,
                subtitle: r.app.genericName || r.app.comment,
                iconSource: Quickshell.iconPath(r.app.icon, true),
                icon: "app-window", // reserva, se o app não tiver ícone
                app: r.app
            }));
    }

    function activate(item, alt: bool) {
        const app = item.app;

        // Conta o uso (objeto novo pro JsonAdapter perceber a mudança)
        const counts = Object.assign({}, usage.counts);
        counts[app.id] = (counts[app.id] ?? 0) + 1;
        usage.counts = counts;

        // "uwsm app": o app vira unidade do systemd (igual aos seus atalhos)
        if (app.runInTerminal)
            Quickshell.execDetached(["uwsm", "app", "--", "kitty", "-e", ...app.command]);
        else
            Quickshell.execDetached(["uwsm", "app", "--", `${app.id}.desktop`]);
    }

    // Contagem de uso salva em disco (mesmo arquivo de antes: a contagem continua)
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
