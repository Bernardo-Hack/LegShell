import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.bar.parts

// Bell on the bar: how many notifications are in the history.
//   click = opens the launcher's Notifications section   |   right click = Do not disturb
BarItem {

    // Floating hint (BarWidget shows it with the mouse over the widget)
    readonly property string tip: [
        Notifications.count === 0 ? I18n.t("Nenhuma notificação")
            : Notifications.count === 1 ? I18n.t("1 notificação") : I18n.t("%1 notificações", Notifications.count),
        Notifications.dnd ? I18n.t("Não perturbe ligado (botão direito desliga)") : I18n.t("Botão direito: não perturbe")
    ].join("\n")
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
