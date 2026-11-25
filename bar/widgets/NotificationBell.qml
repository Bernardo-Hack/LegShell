import QtQuick
import qs.theme
import qs.components
import qs.services

// Sino na barra: quantas notificações há no histórico.
//   clique = abre a seção Notificações do launcher   |   clique direito = Não perturbe
BarItem {
    icon: {
        if (Notifications.dnd) return "bell-off";
        if (Notifications.count > 0) return "bell-dot";
        return "bell";
    }
    iconColor: Notifications.dnd ? Theme.colors.error : Theme.colors.secondary
    text: Notifications.count > 0 ? Notifications.count : ""

    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            Notifications.dnd = !Notifications.dnd;
        else
            Launcher.toggleSection("notifications");
    }
}
