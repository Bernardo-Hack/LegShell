pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick

// Current media player (Spotify, Firefox, mpv... anything that speaks MPRIS).
Singleton {
    id: root

    readonly property var players: Mpris.players.values

    // Preference: one that is playing; otherwise, the first in the list.
    readonly property MprisPlayer player: players.find(p => p.isPlaying) ?? players[0] ?? null

    readonly property bool hasPlayer: player !== null
    readonly property bool isPlaying: player?.isPlaying ?? false
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""

    // "Artist — Song", or just the song if there's no artist.
    readonly property string label: artist ? `${artist} — ${title}` : title

    function togglePlaying() { if (player?.canTogglePlaying) player.togglePlaying(); }
    function play() { if (player?.canPlay) player.play(); }
    function pause() { if (player?.canPause) player.pause(); }
    function next() { if (player?.canGoNext) player.next(); }
    function previous() { if (player?.canGoPrevious) player.previous(); }

    // qs ipc call media toggle | play | pause | next | previous | listPlayers | get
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
