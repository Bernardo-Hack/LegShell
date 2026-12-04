import Quickshell
import QtQuick
import qs.config
import qs.launcher
import qs.services

// "Volume dos apps": each app playing sound right now (Audio.apps: Spotify,
// Firefox, a game, a call... player or not), with its own volume on top of the
// output's. Shares the Mídia tab, under the players (Launcher.tabInfo.media).
//   ←/→ volume ±5%   ⏎ mute / unmute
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
                    node: n   // PwNode (QObject: the reference survives the copy)
                };
            });
    }

    // The app's icon from the theme ("spotify", "firefox"), "" = none (the
    // speaker icon shows instead)
    function iconFor(node): string {
        const props = node.properties ?? {};
        const names = [props["application.icon-name"], props["application.process.binary"], props["application.name"]]
            .filter(n => n).map(n => String(n).toLowerCase());
        for (const name of names) {
            const path = Quickshell.iconPath(name, true);
            if (path) return path;
            // No icon with that name: the app's .desktop file says which one
            // (Spotify's is "spotify-launcher", in spotify-launcher.desktop,
            // StartupWMClass=Spotify)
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

    // ⏎ mute / unmute (the launcher stays open)
    function activate(item, alt: bool) {
        Audio.toggleNodeMute(item.node);
        return true;
    }

    // ←/→ ±5%
    function adjust(item, step: int) {
        Audio.setNodeVolume(item.node, (item.node.audio?.volume ?? 0) + step * 0.05);
    }
}
