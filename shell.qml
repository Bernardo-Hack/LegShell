//@ pragma UseQApplication
// UseQApplication: needed by the tray's QsMenuAnchor, which shows the apps'
// menus as native Qt menus. Pragmas are only read at startup: after changing
// this line, restart the shell (systemctl --user restart quickshell).

import Quickshell
import qs.bar
import qs.panels

ShellRoot {
    Bar {}
    SessionMenu {}
    NotificationPopups {}
    AppLauncher {}
    OsdPopup {}
}
