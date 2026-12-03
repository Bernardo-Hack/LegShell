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
// Each monitor can go without it, and turn each widget off (Configurações →
// Barra: Preferences.barShown / barWidget).
Scope {
    Variants {
        model: Quickshell.screens.filter(s => Preferences.barShown(s.name))

        PanelWindow {
            id: window

            required property var modelData
            screen: modelData

            readonly property bool atBottom: Preferences.barPosition === "bottom"

            // Is this widget on, on this monitor? Widgets that also hide
            // themselves (no player, empty tray...) take it as "shown"; the
            // rest as "visible"
            function on(widget: string): bool { return Preferences.barWidget(modelData.name, widget); }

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

                SystemStats { visible: window.on("stats") }

                Workspaces {
                    visible: window.on("workspaces")
                    screen: window.screen
                }

                ActiveWindow { shown: window.on("window") }
            }

            // Center
            RowLayout {
                anchors.centerIn: parent
                spacing: Theme.spacing.md

                Date { visible: window.on("date") }

                // Launcher
                IconButton {
                    visible: window.on("launcher")
                    icon: "layout-grid"
                    iconColor: Theme.colors.secondary
                    onClicked: Launcher.toggle()
                }

                Clock { visible: window.on("clock") }
            }

            // Right
            RowLayout {
                anchors {
                    right: parent.right
                    rightMargin: Theme.bar.padding
                    verticalCenter: parent.verticalCenter
                }
                spacing: Theme.spacing.md

                PrivacyIndicator { shown: window.on("privacy") }

                MediaPlayer { shown: window.on("media") }

                Tray { shown: window.on("tray") }

                // Notifications, Network + Volume close together, as a group
                Capsule {
                    // Gone with all of them off. (From the settings, not from
                    // the items' "visible": inside a hidden capsule they all
                    // read false, and it would never come back)
                    visible: window.on("notifications") || window.on("network") || window.on("volume")
                        || (window.on("keepawake") && Idle.keepAwake)
                    padding: Theme.spacing.xs
                    spacing: 0

                    KeepAwake { shown: window.on("keepawake") }

                    NotificationBell { visible: window.on("notifications") }

                    NetworkIndicator { visible: window.on("network") }

                    Volume { shown: window.on("volume") }
                }

                IconButton {
                    visible: window.on("power")
                    icon: "power"
                    iconColor: Theme.colors.error
                    onClicked: Session.toggleMenu()
                }
            }
        }
    }
}
