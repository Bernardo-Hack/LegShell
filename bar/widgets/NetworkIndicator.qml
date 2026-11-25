import Quickshell
import QtQuick
import qs.theme
import qs.components
import qs.services

// Ícone de rede: cabo / força do Wi-Fi / desconectado.
//   clique = abre o nmtui no terminal
BarItem {
    icon: Network.icon
    iconColor: {
        if (!Network.connected) return Theme.colors.error;
        if (Network.limited) return Theme.colors.tertiary;
        return Theme.colors.secondary;
    }

    // "uwsm app": vira unidade própria do systemd, e não morre se a shell reiniciar
    onClicked: Quickshell.execDetached(["uwsm", "app", "--", "kitty", "-e", "nmtui"])
}
