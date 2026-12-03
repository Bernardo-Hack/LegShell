import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick
import qs.config
import qs.theme
import qs.components
import qs.bar.parts

// System tray icons (Discord, Steam, nm-applet...).
//   click = opens the app   |   right click = menu   |   middle click = secondary action
Capsule {
    id: root

    // Only shown when it has something to show (the bar reads it:
    // bar/BarWidget.qml)
    readonly property bool wanted: SystemTray.items.values.length > 0

    padding: Theme.spacing.xs
    spacing: 0

    // The apps' menus (they come over D-Bus), in the shell's style. One for all
    // the icons: it opens under (bar at the bottom: above) the one that was right-clicked.
    PopupMenu {
        id: popup
        upward: root.QsWindow.window?.atBottom ?? false   // (this monitor's bar: Bar.qml)
    }

    Repeater {
        model: SystemTray.items.values

        delegate: Rectangle {
            id: trayItem

            required property SystemTrayItem modelData

            implicitWidth: Theme.bar.itemHeight
            implicitHeight: Theme.bar.itemHeight
            radius: Theme.radius.pill(height)
            color: mouseArea.containsMouse ? Theme.colors.surface : Qt.alpha(Theme.colors.surface, 0)
            Behavior on color { ColorAnim { duration: Theme.anim.fast } }

            IconImage {
                anchors.centerIn: parent
                source: trayItem.modelData.icon
                implicitSize: 16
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
                        item.hasMenu && popup.toggle(item.menu, trayItem);
                    else
                        item.activate();
                }

                onWheel: wheel => trayItem.modelData.scroll(wheel.angleDelta.y, false)

                // Floating hint: what the app calls itself
                BarTip {
                    anchor: trayItem
                    text: trayItem.modelData.tooltipTitle || trayItem.modelData.title || trayItem.modelData.id
                }
            }
        }
    }
}
