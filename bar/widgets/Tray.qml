import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick
import qs.theme
import qs.components

// System tray icons (Discord, Steam, nm-applet...).
//   click = opens the app   |   right click = menu   |   middle click = secondary action
Capsule {
    id: root

    visible: SystemTray.items.values.length > 0
    padding: Theme.spacing.xs
    spacing: 0

    Repeater {
        model: SystemTray.items.values

        delegate: Rectangle {
            id: trayItem

            required property SystemTrayItem modelData

            implicitWidth: Theme.bar.itemHeight
            implicitHeight: Theme.bar.itemHeight
            radius: Theme.radius.pill(height)
            color: mouseArea.containsMouse ? Theme.colors.surface : Qt.alpha(Theme.colors.surface, 0)
            Behavior on color { ColorAnimation { duration: Theme.anim.fast } }

            IconImage {
                anchors.centerIn: parent
                source: trayItem.modelData.icon
                implicitSize: 16
            }

            // Opens the app's menu (which comes over D-Bus) anchored to this icon.
            QsMenuAnchor {
                id: menu
                menu: trayItem.modelData.menu
                anchor.item: trayItem
                anchor.edges: Edges.Bottom
                anchor.gravity: Edges.Bottom
            }

            MouseArea {
                id: mouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                onClicked: mouse => {
                    const item = trayItem.modelData;
                    if (mouse.button === Qt.MiddleButton)
                        item.secondaryActivate();
                    else if (mouse.button === Qt.RightButton || item.onlyMenu)
                        item.hasMenu && menu.open();
                    else
                        item.activate();
                }

                onWheel: wheel => trayItem.modelData.scroll(wheel.angleDelta.y, false)
            }
        }
    }
}
