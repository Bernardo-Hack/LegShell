import Quickshell
import QtQuick
import qs.config
import qs.launcher
import qs.services

Provider {
    id: root

    key: "appvolume"
    name: I18n.t("Volume dos apps")
    icon: "audio-lines"
    tab: "media"
    maxInAll: 2
    allNeedsQuery: true
    hint: I18n.t("←→ volume   ⏎ mudo")
    preview: Component { AppVolumePreview {} }

    function search(text: string): var {
        const query = normalize(text.trim());
        return Audio.apps
            .filter(n => !query || normalize([Audio.appName(n), Audio.appMedia(n)].join(" ")).includes(query))
            .map(n => {
                const muted = n.audio?.muted ?? false;
                const volume = Math.round((n.audio?.volume ?? 0) * 100);
                return {
                    key: "appvolume:" + n.id,
                    title: Audio.appName(n),
                    subtitle: [Audio.appMedia(n), muted ? I18n.t("mudo") : volume + "%"].filter(t => t).join(" · "),
                    iconSource: iconFor(n),
                    icon: muted ? "volume-x" : "volume-2",
                    node: n
                };
            });
    }

    function iconFor(node): string {
        const props = node.properties ?? {};
        const names = [props["application.icon-name"], props["application.process.binary"], props["application.name"]]
            .filter(n => n).map(n => String(n).toLowerCase());
        for (const name of names) {
            const path = Quickshell.iconPath(name, true);
            if (path) return path;
            const entry = DesktopEntries.heuristicLookup(name)
                ?? DesktopEntries.applications.values.find(e => (e.startupClass ?? "").toLowerCase() === name
                                                               || e.id.toLowerCase().startsWith(name));
            if (entry?.icon) {
                const fromEntry = Quickshell.iconPath(entry.icon, true);
                if (fromEntry) return fromEntry;
            }
        }
        return "";
    }

    function activate(item, alt: bool) {
        Audio.toggleNodeMute(item.node);
        return true;
    }

    function canWheel(item): bool { return true; }
    function wheel(item, step: int) { adjust(item, step); }

    function adjust(item, step: int) {
        Audio.setNodeVolume(item.node, (item.node.audio?.volume ?? 0) + step * 0.05);
    }
}
