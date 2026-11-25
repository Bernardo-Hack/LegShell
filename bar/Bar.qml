import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services
import qs.bar.widgets

// A barra: uma janela por monitor, com 3 seções (início, centro, fim).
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

            // A janela é transparente; quem desenha o fundo é o Rectangle
            // abaixo, porque ele sabe arredondar só os cantos de baixo.
            color: "transparent"

            Rectangle {
                anchors.fill: parent
                color: Theme.colors.surface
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

                // Launcher
                IconButton {
                    icon: "layout-grid"
                    iconColor: Theme.colors.secondary
                    onClicked: Launcher.toggle()
                }

                Workspaces {
                    screen: window.screen
                }

                ActiveWindow {}
            }

            // Center
            RowLayout {
                anchors.centerIn: parent
                spacing: Theme.spacing.md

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

                SystemStats {}

                Tray {}

                NotificationBell {}

                // Rede + volume coladinhos, como um grupo
                RowLayout {
                    spacing: 0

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
