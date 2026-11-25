pragma Singleton

import Quickshell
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
    function next() { if (player?.canGoNext) player.next(); }
    function previous() { if (player?.canGoPrevious) player.previous(); }
}
