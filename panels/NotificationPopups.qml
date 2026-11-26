import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

// Notification popups in the bottom-left corner (like in Noctalia),
// on the focused monitor. Newest on top.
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

        anchors {
            bottom: true
            left: true
        }
        margins {
            left: 20
            bottom: 8
        }

        // The window is exactly the size of the cards: outside them, clicks
        // go straight through to the windows below.
        implicitWidth: 360
        implicitHeight: column.implicitHeight

        exclusionMode: ExclusionMode.Ignore // doesn't push windows away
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
                    Layout.fillWidth: true
                }
            }
        }
    }
}
