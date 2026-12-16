import Quickshell
import Quickshell.Wayland
import QtQuick

// A full-screen window on top of everything (the bars included) that takes
// the whole keyboard: the launcher, the session menu, the dialogs, the lock
// and login screens... Transparent: what it draws is up to its content.
//
//   OverlayWindow {
//       name: "qs-session"          // the layer's namespace (Hyprland layer rules)
//       screen: Screens.focused
//   }
//
// Only one of several windows should take the keyboard? Set
// WlrLayershell.keyboardFocus on it (None on the others).
PanelWindow {
    property string name

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: name
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    color: "transparent"
}
