import QtQuick
import qs.theme
import qs.components
import qs.services

// Bell on the bar: how many notifications are in the history.
//   click = opens the launcher's Notifications section   |   right click = Do not disturb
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
