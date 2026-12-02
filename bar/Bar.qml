import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.bar.widgets

// The bar: one window per monitor, with 3 sections (start, center, end).
// At the top or the bottom of the screen (Preferences.barPosition).
Scope {
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: window

            required property var modelData
            screen: modelData

            readonly property bool atBottom: Preferences.barPosition === "bottom"

            anchors {
                top: !atBottom
                bottom: atBottom
                left: true
                right: true
            }

            implicitHeight: Theme.bar.height

            // The window is transparent; the background is drawn by the Rectangle
            // below, because it can round only the corners away from the screen's edge.
            color: "transparent"

            Rectangle {
                anchors.fill: parent
                color: Theme.colors.panel
                topLeftRadius: window.atBottom ? Theme.bar.radius : 0
                topRightRadius: window.atBottom ? Theme.bar.radius : 0
                bottomLeftRadius: window.atBottom ? 0 : Theme.bar.radius
                bottomRightRadius: window.atBottom ? 0 : Theme.bar.radius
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

                PrivacyIndicator {}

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
