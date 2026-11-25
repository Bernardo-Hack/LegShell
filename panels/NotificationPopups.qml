import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

// Popups de notificação no canto inferior esquerdo (como no seu Noctalia),
// no monitor com foco. Mais nova em cima.
Scope {
    // qs ipc call notifications toggle | dnd | clear
    IpcHandler {
        target: "notifications"

        function toggle(): void { Launcher.toggleSection("notifications"); }
        function dnd(): void { Notifications.dnd = !Notifications.dnd; }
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

        // A janela tem exatamente o tamanho dos cartões: fora deles, o clique
        // passa direto pras janelas de baixo.
        implicitWidth: 360
        implicitHeight: column.implicitHeight

        exclusionMode: ExclusionMode.Ignore // não empurra as janelas
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "qs-notifications"
        color: "transparent"

        ColumnLayout {
            id: column
            width: parent.width
            spacing: Theme.spacing.md

            Repeater {
                // ScriptModel em vez da lista direto: quando chega uma notificação nova,
                // ele só CRIA o cartão novo. Com a lista crua, o Repeater recriaria
                // todos (animação de entrada e timer de todo mundo reiniciando).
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
