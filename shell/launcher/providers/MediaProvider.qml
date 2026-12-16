import Quickshell
import Quickshell.Services.Mpris
import QtQuick
import qs.config
import qs.launcher
import qs.services

Provider {
    id: root

    key: "media"
    name: I18n.t("Mídia")
    icon: "music"
    shortcut: "Super+A"
    tab: "media"
    maxInAll: 2
    allNeedsQuery: true
    hint: I18n.t("⏎ tocar/pausar   ←→ 10 s   ⇧↑↓ faixa")
    preview: Component { MediaPreview {} }

    function search(text: string): var {
        const query = normalize(text.trim());
        return Media.players
            .filter(p => !query || normalize([p.identity, p.trackTitle, p.trackArtist, p.trackAlbum].join(" ")).includes(query))
            .map(p => ({
                key: "player:" + p.dbusName,
                title: p.trackTitle || p.identity,
                subtitle: [p.trackArtist, p.identity, stateName(p)].filter(t => t).join(" · "),
                iconSource: p.trackArtUrl,
                icon: "music",
                player: p
            }));
    }

    function stateName(p): string {
        return p.playbackState === MprisPlaybackState.Playing ? I18n.t("tocando")
             : p.playbackState === MprisPlaybackState.Paused ? I18n.t("pausado")
             : I18n.t("parado");
    }

    function activate(item, alt: bool) {
        const p = item.player;
        if (alt) { if (p.canGoNext) p.next(); }
        else Media.togglePlaying(p);
        return true;
    }

    function canWheel(item): bool { return item.player?.volumeSupported ?? false; }
    function wheel(item, step: int) {
        const p = item.player;
        if (p?.volumeSupported) p.volume = Math.max(0, Math.min(1, Math.round((p.volume + step * 0.05) * 100) / 100));
    }

    function adjust(item, step: int) {
        Media.seek(step * 10, item.player);
    }

    function navigate(item, step: int) {
        const p = item.player;
        if (step < 0 && p.canGoPrevious) p.previous();
        else if (step > 0 && p.canGoNext) p.next();
    }
}
