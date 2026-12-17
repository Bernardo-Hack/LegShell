//@ pragma UseQApplication
//@ pragma ShellId legshell
// ShellId: the state / cache folders are ~/.local/state/quickshell/by-shell/legshell
// (and ~/.cache/...), whatever folder the shell is installed in.
// UseQApplication: needed by the tray's QsMenuAnchor, which shows the apps'
// menus as native Qt menus. Pragmas are only read at startup: after changing
// this line, restart the shell (systemctl --user restart legshell).

import Quickshell
import qs.bar
import qs.panels
import qs.wallpaper
import qs.services
import qs.theme

ShellRoot {
    // Services that must run from the start, though nothing on screen uses them
    // then (the launcher's pages only load when it opens): work of their own
    // (the night light, the update check) or an IPC target for the binds
    // (brightness keys). A singleton only starts once something mentions it,
    // so they're mentioned here.
    readonly property var backgroundServices: [AppThemes, GreeterSync, AutoTheme, Run, WindowLook, ThemeFile, PaletteEditor,
                                             NightLight, Brightness, Power, Updates]

    Wallpaper {}
    Bar {}
    SessionMenu {}
    NotificationPopups {}
    AppLauncher {}
    OsdPopup {}
    ScreenshotOverlay {}
    WindowSwitcher {}
    LockScreen {}
    PolkitDialog {}
    PlacementEditor {}
    DockPanel {}
}
