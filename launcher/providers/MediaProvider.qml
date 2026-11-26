import Quickshell
import Quickshell.Services.Mpris
import QtQuick
import qs.config
import qs.launcher
import qs.services

// "Mídia" section: the open media players (Spotify, Firefox, mpv... anything
// that speaks MPRIS) on the left, and what's playing on the right (cover,
// progress, controls — MediaPreview.qml).
//   ⏎ play/pause   ⇧⏎ next track   ⇧←/⇧→ back/forward 10 s   ⇧↑/⇧↓ previous/next track
// Enter keeps the launcher open, so you can keep controlling it.
Provider {
    id: root

    key: "media"
    name: I18n.t("Mídia")
    icon: "music"
    shortcut: "Super+A"
    maxInAll: 2
    allNeedsQuery: true
    hint: I18n.t("⏎ tocar/pausar   ⇧←→ 10 s   ⇧↑↓ faixa")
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
                player: p   // MprisPlayer (QObject: the reference survives the copy)
            }));
    }

    function stateName(p): string {
        return p.playbackState === MprisPlaybackState.Playing ? I18n.t("tocando")
             : p.playbackState === MprisPlaybackState.Paused ? I18n.t("pausado")
             : I18n.t("parado");
    }

    // Seconds → "3:07" (or "1:02:03")
    function formatTime(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds));
        const pad = n => String(n).padStart(2, "0");
        const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60;
        return h > 0 ? `${h}:${pad(m)}:${pad(s % 60)}` : `${m}:${pad(s % 60)}`;
    }

    // ===== Actions (keyboard; the page's buttons call the player directly) =====
    function activate(item, alt: bool) {
        const p = item.player;
        if (alt) { if (p.canGoNext) p.next(); }
        else Media.togglePlaying(p);
        return true;   // keep the launcher open
    }

    // ⇧←/⇧→: 10 seconds back/forward
    function adjust(item, step: int) {
        const p = item.player;
        if (p.canSeek && p.positionSupported)
            p.position = Math.max(0, Math.min(p.length || Infinity, p.position + step * 10));
    }

    // ⇧↑/⇧↓: previous/next track
    function navigate(item, step: int) {
        const p = item.player;
        if (step < 0 && p.canGoPrevious) p.previous();
        else if (step > 0 && p.canGoNext) p.next();
    }
}
