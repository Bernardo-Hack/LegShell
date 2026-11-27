import QtQuick
import qs.theme
import qs.components
import qs.services

// Currently playing media, with the song's cover next to its name. Hidden when no player is open.
//   click = play/pause   |   right click = next   |   middle click = previous
BarItem {
    visible: Media.hasPlayer && Media.label !== ""

    icon: Media.isPlaying ? "pause" : "play"
    iconColor: Theme.colors.secondary
    text: Media.label
    image: Media.artUrl
    bold: false
    maxTextWidth: 220

    onClicked: mouse => {
        if (mouse.button === Qt.RightButton) Media.next();
        else if (mouse.button === Qt.MiddleButton) Media.previous();
        else Media.togglePlaying();
    }
}
