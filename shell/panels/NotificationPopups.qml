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

        // Placed by hand (Configurações → Painéis → Notificações → Personalizado): { x, y } of the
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
        // Where the cards go: their gap to each anchored edge
        readonly property real gapLeft: custom ? Math.max(0, Math.min(custom.x, (screen?.width ?? 0) - Theme.panels.notificationWidth))
            : Theme.panels.notificationMarginX
        readonly property real gapTop: custom ? Math.max(0, Math.min(custom.y, (screen?.height ?? 0) - column.implicitHeight))
            : Theme.panels.notificationMarginY
        readonly property real gapRight: Theme.panels.notificationMarginX
        readonly property real gapBottom: Theme.panels.notificationMarginY

        // Room for the cards' shadow (Theme.surface.shadowRoom) on each side:
        // taken from the gap on an anchored side (so the cards stay put), all
        // of it on a free one
        readonly property int room: Theme.surface.shadowRoom
        readonly property int padLeft: anchors.left ? Math.min(room, gapLeft) : room
        readonly property int padRight: anchors.right ? Math.min(room, gapRight) : room
        readonly property int padTop: anchors.top ? Math.min(room, gapTop) : room
        readonly property int padBottom: anchors.bottom ? Math.min(room, gapBottom) : room
        margins {
            left: gapLeft - padLeft
            right: gapRight - padRight
            top: gapTop - padTop
            bottom: gapBottom - padBottom
        }

        // Only the cards take clicks: around them (the room for the shadow)
        // they go straight through to the windows below.
        implicitWidth: Theme.panels.notificationWidth + padLeft + padRight
        implicitHeight: column.implicitHeight + padTop + padBottom
        mask: Region { item: column }

        // Stays clear of the bar (when they share an edge), and doesn't push windows
        // away. Custom: the margins count from the screen's edge, bar or not.
        exclusionMode: custom ? ExclusionMode.Ignore : ExclusionMode.Normal
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "qs-notifications"
        color: "transparent"

        ColumnLayout {
            id: column
            x: window.padLeft
            y: window.padTop
            width: Theme.panels.notificationWidth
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
