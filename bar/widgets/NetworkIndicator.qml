import Quickshell
import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.bar.parts

// Network icon: cable / Wi-Fi strength / disconnected.
//   click = opens nmtui in a terminal
BarItem {

    // Floating hint (BarWidget shows it with the mouse over the widget)
    readonly property string tip: !Network.connected ? I18n.t("Sem conexão")
        : [
            Network.isWired ? I18n.t("Cabo · %1", Network.interfaceName)
                : `${I18n.t("Wi-Fi")}: ${Network.name} · ${Math.round(Network.signal <= 1 ? Network.signal * 100 : Network.signal)}%`,
            Network.ipAddress,
            Network.limited ? I18n.t("Sem acesso à internet") : ""
        ].filter(t => t).join("\n")
    icon: Network.icon
    iconColor: {
        if (!Network.connected) return Theme.colors.error;
        if (Network.limited) return Theme.colors.tertiary;
        return Theme.colors.secondary;
    }

    // "uwsm app": becomes its own systemd unit, so it survives a shell restart
    onClicked: Quickshell.execDetached(["uwsm", "app", "--", "kitty", "-e", "nmtui"])
}
