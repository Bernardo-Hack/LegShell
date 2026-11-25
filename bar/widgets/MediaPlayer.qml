import QtQuick
import qs.theme
import qs.components
import qs.services

// Música tocando agora. Some quando não há player aberto.
//   clique = play/pause   |   clique direito = próxima   |   clique do meio = anterior
BarItem {
    visible: Media.hasPlayer && Media.label !== ""

    icon: Media.isPlaying ? "pause" : "play"
    iconColor: Theme.colors.secondary
    text: Media.label
    bold: false
    maxTextWidth: 220

    onClicked: mouse => {
        if (mouse.button === Qt.RightButton) Media.next();
        else if (mouse.button === Qt.MiddleButton) Media.previous();
        else Media.togglePlaying();
    }
}
