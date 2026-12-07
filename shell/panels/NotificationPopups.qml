import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services

// Notification popups on the focused monitor, in a corner or at the middle of
// the top/bottom edge (Preferences.notificationPosition). Newest on top.
Scope {
    // qs -c legshell ipc call notifications toggleDnd | clear
    IpcHandler {
        target: "notifications"

        // (The list itself is a launcher section: qs -c legshell ipc call launcher toggleSection notifications)
        function toggleDnd(): void { Notifications.dnd = !Notifications.dnd; }
        function clear(): void { Notifications.clearAll(); }
    }

    PanelWindow {
        id: window

        screen: Screens.focused
        visible: Notifications.popups.length > 0

        // Placed by hand (Configurações → Posição → Personalizado): { x, y } of the
        // top-left corner, kept inside this monitor (it may be smaller, or the
        // stack taller, than when it was placed). Otherwise a preset:
        // "bottom-left" → ["bottom", "left"]; "center" = no side anchor (layer-shell centers it).
        readonly property var custom: Preferences.notificationPosition === "custom"
            ? Preferences.customPosition("notifications") : null
        readonly property var place: custom ? ["top", "left"]
            : Preferences.notificationPosition === "custom" ? ["bottom", "left"]   // no place saved: the default
            : Preferences.notificationPosition.split("-")

        anchors {
            top: place[0] === "top"
            bottom: place[0] === "bottom"
            left: place[1] === "left"
            right: place[1] === "right"
        }
        margins {
            left: custom ? Math.max(0, Math.min(custom.x, (screen?.width ?? 0) - implicitWidth)) : Theme.panels.notificationMarginX
            right: Theme.panels.notificationMarginX
            top: custom ? Math.max(0, Math.min(custom.y, (screen?.height ?? 0) - implicitHeight)) : Theme.panels.notificationMarginY
            bottom: Theme.panels.notificationMarginY
        }

        // The window is exactly the size of the cards: outside them, clicks
        // go straight through to the windows below.
        implicitWidth: Theme.panels.notificationWidth
        implicitHeight: column.implicitHeight

        // Stays clear of the bar (when they share an edge), and doesn't push windows
        // away. Custom: the margins count from the screen's edge, bar or not.
        exclusionMode: custom ? ExclusionMode.Ignore : ExclusionMode.Normal
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "qs-notifications"
        color: "transparent"

        ColumnLayout {
            id: column
            width: parent.width
            spacing: Theme.spacing.md

            Repeater {
                // ScriptModel instead of the plain list: when a new notification arrives,
                // it only CREATES the new card. With the raw list, the Repeater would recreate
                // all of them (everyone's enter animation and timer restarting).
                model: ScriptModel {
                    values: Notifications.popups
                }

                delegate: NotificationCard {
                    required property var modelData
                    notification: modelData
                    popup: true
                    // Comes in from the nearest side: left/right, or the top/bottom edge when centered
                    slideFrom: window.custom
                        ? (window.custom.x + window.implicitWidth / 2 < (window.screen?.width ?? 0) / 2 ? "left" : "right")
                        : window.place[1] === "center" ? window.place[0] : window.place[1]
                    Layout.fillWidth: true
                }
            }
        }
    }
}
