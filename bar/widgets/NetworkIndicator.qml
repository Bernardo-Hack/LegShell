import Quickshell
import QtQuick
import qs.theme
import qs.components
import qs.services

// Network icon: cable / Wi-Fi strength / disconnected.
//   click = opens nmtui in a terminal
BarItem {
    icon: Network.icon
    iconColor: {
        if (!Network.connected) return Theme.colors.error;
        if (Network.limited) return Theme.colors.tertiary;
        return Theme.colors.secondary;
    }

    // "uwsm app": becomes its own systemd unit, so it survives a shell restart
    onClicked: Quickshell.execDetached(["uwsm", "app", "--", "kitty", "-e", "nmtui"])
}
