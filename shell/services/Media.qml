pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick

// Current media player (Spotify, Firefox, mpv... anything that speaks MPRIS).
Singleton {
    id: root

    // The current player first (the launcher's list follows this order)
    readonly property var players: {
        const all = Mpris.players.values;
        return player ? [player, ...all.filter(p => p !== player)] : all;
    }

    // The last player that STARTED playing. Pausing it keeps it current, so a
    // paused Spotify isn't swapped for a Firefox tab that's been idle for ages.
    // (Becomes null by itself when that player closes.)
    property MprisPlayer lastPlayer: null
    onLastPlayerChanged: if (lastPlayer) persist.lastName = lastPlayer.dbusName

    // Survives config reloads (the players don't change state then)
    PersistentProperties {
        id: persist
        reloadableId: "media"
        property string lastName: ""
    }

    Instantiator {
        model: Mpris.players
        Connections {
            required property MprisPlayer modelData
            target: modelData
            // Already playing when the shell starts / the player shows up
            // (or it was the last one before a reload)
            Component.onCompleted: {
                if (modelData.isPlaying ? !root.lastPlayer?.isPlaying
                                        : !root.lastPlayer && modelData.dbusName === persist.lastName)
                    root.lastPlayer = modelData;
            }
            function onPlaybackStateChanged() {
                if (modelData.isPlaying) root.lastPlayer = modelData;
            }
        }
    }

    // Preference: the last one that started, if it's playing; else any one that's
    // playing; else the last one that played; else the first in the list.
    readonly property MprisPlayer player: {
        const all = Mpris.players.values;
        const last = all.includes(lastPlayer) ? lastPlayer : null;
        return (last?.isPlaying ? last : null) ?? all.find(p => p.isPlaying) ?? last ?? all[0] ?? null;
    }

    readonly property bool hasPlayer: player !== null
    readonly property bool isPlaying: player?.isPlaying ?? false
    // "playing" / "paused" / "stopped" ("" = no player)
    readonly property string state: !player ? ""
        : player.playbackState === MprisPlaybackState.Playing ? "playing"
        : player.playbackState === MprisPlaybackState.Paused ? "paused"
        : "stopped"
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    // Cover of the track (file:// or http(s)://), "" when the player doesn't send one
    readonly property string artUrl: player?.trackArtUrl ?? ""

    // "Artist — Song", or just the song if there's no artist.
    readonly property string label: artist ? `${artist} — ${title}` : title

    // Play / pause go through here (bar, launcher, IPC/keys): besides acting, they
    // announce the state they're asking for, so the OSD can show it RIGHT AWAY.
    // (Spotify only reports "paused" ~265 ms later — it fades the audio out first.)
    // "p" = a specific player (the Media tab's), or the current one.
    signal stateRequested(string state, var p)

    function togglePlaying(p) {
        p = p ?? player;
        if (!p?.canTogglePlaying) return;
        stateRequested(p.isPlaying ? "paused" : "playing", p);
        p.togglePlaying();
    }
    function play(p) {
        p = p ?? player;
        if (!p?.canPlay || p.isPlaying) return;
        stateRequested("playing", p);
        p.play();
    }
    function pause(p) {
        p = p ?? player;
        if (!p?.canPause || !p.isPlaying) return;
        stateRequested("paused", p);
        p.pause();
    }
    // Jumps "seconds" forward (negative = back) in the song.
    // Players update their position with a delay: steps that come close
    // together (scrolling) add up from the last target, not from the old position.
    property real seekTarget: 0
    Timer { id: seekSettle; interval: 600 }
    function seek(seconds: real, p) {
        p = p ?? player;
        if (!p?.canSeek || !p.positionSupported) return;
        const from = seekSettle.running ? seekTarget : p.position;
        seekTarget = Math.max(0, Math.min(p.length || Infinity, from + seconds));
        p.position = seekTarget;
        seekSettle.restart();
    }

    function next() { if (player?.canGoNext) player.next(); }
    function previous() { if (player?.canGoPrevious) player.previous(); }

    // qs -c legshell ipc call media toggle | play | pause | next | previous | listPlayers | get
    // Acts on "player" above: the one playing, or the first one.
    IpcHandler {
        target: "media"

        function toggle(): void { root.togglePlaying(); }
        function play(): void { root.play(); }
        function pause(): void { root.pause(); }
        function next(): void { root.next(); }
        function previous(): void { root.previous(); }

        // "* Spotify (playing)" — the marked one is what the commands act on
        function listPlayers(): string {
            return root.players.map(p => `${p === root.player ? "*" : " "} ${p.identity}${p.isPlaying ? " (playing)" : ""}`).join("\n");
        }

        function get(): string {
            if (!root.hasPlayer) return "no player";
            return `${root.isPlaying ? "playing" : "paused"} · ${root.label} · ${root.player.identity}`;
        }
    }
}
