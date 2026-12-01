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
    // qs ipc call notifications toggleDnd | clear
    IpcHandler {
        target: "notifications"

        // (The list itself is a launcher section: qs ipc call launcher toggleSection notifications)
        function toggleDnd(): void { Notifications.dnd = !Notifications.dnd; }
        function clear(): void { Notifications.clearAll(); }
    }

    PanelWindow {
        id: window

        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        visible: Notifications.popups.length > 0

        // "bottom-left" → ["bottom", "left"]; "center" = no side anchor (layer-shell centers it)
        readonly property var place: Preferences.notificationPosition.split("-")

        anchors {
            top: place[0] === "top"
            bottom: place[0] === "bottom"
            left: place[1] === "left"
            right: place[1] === "right"
        }
        margins {
            left: 20
            right: 20
            top: 8
            bottom: 8
        }

        // The window is exactly the size of the cards: outside them, clicks
        // go straight through to the windows below.
        implicitWidth: 360
        implicitHeight: column.implicitHeight

        // Stays clear of the bar (when they share an edge), and doesn't push windows away
        exclusionMode: ExclusionMode.Normal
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
                    slideFrom: window.place[1] === "center" ? window.place[0] : window.place[1]
                    Layout.fillWidth: true
                }
            }
        }
    }
}
