import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

// A "pílula" do OSD, embaixo e no centro da tela com foco.
Scope {
    PanelWindow {
        id: window

        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

        // Continua visível durante o fade-out (senão sumiria de uma vez).
        visible: Osd.visible || card.opacity > 0

        // Só "bottom": sem left/right, o layer-shell centraliza na horizontal.
        anchors.bottom: true
        margins.bottom: 96

        implicitWidth: card.width
        implicitHeight: card.height

        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-osd"
        color: "transparent"

        // Máscara vazia = a janela não recebe cliques: eles passam direto
        // pro que estiver embaixo. O OSD é só pra ver, nunca atrapalha.
        mask: Region {}

        Rectangle {
            id: card

            readonly property bool hasBar: Osd.value >= 0
            readonly property color accent: Osd.highlight ? Theme.colors.primary : Theme.colors.surfaceText

            width: row.implicitWidth + Theme.spacing.xl * 2
            height: 48
            radius: height / 2
            color: Theme.colors.surface
            border.width: 1
            border.color: Qt.alpha(Theme.colors.outline, 0.5)

            // Aparece subindo um pouco; some descendo.
            opacity: Osd.visible ? 1 : 0
            transform: Translate { y: Osd.visible ? 0 : 12 }
            Behavior on opacity { NumberAnimation { duration: Theme.anim.normal } }

            RowLayout {
                id: row
                anchors.centerIn: parent
                spacing: Theme.spacing.md

                Icon {
                    name: Osd.icon
                    size: 20
                    color: Osd.highlight ? Theme.colors.primary : Theme.colors.secondary
                }

                // Barra de volume (só quando há valor)
                Rectangle {
                    visible: card.hasBar
                    implicitWidth: 160
                    implicitHeight: 6
                    radius: 3
                    color: Theme.colors.surfaceVariant

                    Rectangle {
                        height: parent.height
                        radius: parent.radius
                        width: parent.width * Math.min(1, Math.max(0, Osd.value))
                        color: Osd.label === "Mudo" ? Theme.colors.outline : Theme.colors.primary
                        Behavior on width { NumberAnimation { duration: Theme.anim.fast; easing.type: Easing.OutCubic } }
                    }
                }

                BarText {
                    text: Osd.label
                    // Com barra: largura fixa pro "5%" → "100%" não fazer a pílula pular
                    Layout.preferredWidth: card.hasBar ? 44 : implicitWidth
                    horizontalAlignment: card.hasBar ? Text.AlignRight : Text.AlignLeft
                    color: Osd.highlight ? Theme.colors.primary : Theme.colors.surfaceText
                }
            }
        }
    }
}
