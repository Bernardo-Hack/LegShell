import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services
import qs.bar.widgets

// The bar: one window per monitor, with 3 sections (start, center, end).
Scope {
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: window

            required property var modelData
            screen: modelData

            anchors {
                top: true
                left: true
                right: true
            }

            implicitHeight: Theme.bar.height

            // The window is transparent; the background is drawn by the Rectangle
            // below, because it can round only the bottom corners.
            color: "transparent"

            Rectangle {
                anchors.fill: parent
                color: Theme.colors.panel
                bottomLeftRadius: Theme.bar.radius
                bottomRightRadius: Theme.bar.radius
            }

            // Left
            RowLayout {
                anchors {
                    left: parent.left
                    leftMargin: Theme.bar.padding
                    verticalCenter: parent.verticalCenter
                }
                spacing: Theme.spacing.md

                SystemStats {}

                Workspaces {
                    screen: window.screen
                }

                ActiveWindow {}
            }

            // Center
            RowLayout {
                anchors.centerIn: parent
                spacing: Theme.spacing.md

                Date {}

                // Launcher
                IconButton {
                    icon: "layout-grid"
                    iconColor: Theme.colors.secondary
                    onClicked: Launcher.toggle()
                }

                Clock {}
            }

            // Right
            RowLayout {
                anchors {
                    right: parent.right
                    rightMargin: Theme.bar.padding
                    verticalCenter: parent.verticalCenter
                }
                spacing: Theme.spacing.md

                MediaPlayer {}

                Tray {}


                // Notifications, Network + Volume close together, as a group
                Capsule {
                    padding: Theme.spacing.xs
                    spacing: 0

                    KeepAwake {}

                    NotificationBell {}

                    NetworkIndicator {}

                    Volume {}
                }

                IconButton {
                    icon: "power"
                    iconColor: Theme.colors.error
                    onClicked: Session.toggleMenu()
                }
            }
        }
    }
}
