pragma Singleton

import Quickshell
import Quickshell.Services.Mpris
import QtQuick

// Player de mídia atual (Spotify, Firefox, mpv... qualquer um que fale MPRIS).
Singleton {
    id: root

    readonly property var players: Mpris.players.values

    // Preferência: um que esteja tocando; senão, o primeiro da lista.
    readonly property MprisPlayer player: players.find(p => p.isPlaying) ?? players[0] ?? null

    readonly property bool hasPlayer: player !== null
    readonly property bool isPlaying: player?.isPlaying ?? false
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""

    // "Artista — Música", ou só a música se não tiver artista.
    readonly property string label: artist ? `${artist} — ${title}` : title

    function togglePlaying() { if (player?.canTogglePlaying) player.togglePlaying(); }
    function next() { if (player?.canGoNext) player.next(); }
    function previous() { if (player?.canGoPrevious) player.previous(); }
}
