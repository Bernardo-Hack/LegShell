import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.theme
import qs.components

// Workspaces do Hyprland que pertencem ao monitor DESTA barra.
//   - pílula comprida = workspace ativo no monitor
//   - clique = vai pro workspace
//   - rolar o mouse = próximo/anterior (cima = próximo, igual seus binds)
Capsule {
    id: root

    // A barra passa a tela dela pra cá (cada monitor tem a sua barra).
    required property ShellScreen screen

    // Tamanhos das pílulas (Noctalia: ativa = 2.5x a inativa)
    readonly property int pillSize: 8
    readonly property int activePillWidth: pillSize * 2.5

    // O monitor do Hyprland que corresponde a essa tela.
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)

    // Lista reativa: quando um workspace é criado/destruído/muda de monitor,
    // isso é recalculado sozinho e o Repeater se atualiza.
    // id > 0 tira os workspaces especiais (scratchpad tem id negativo).
    readonly property var workspaces: Hyprland.workspaces.values
        .filter(ws => ws.id > 0 && ws.monitor === root.monitor)
        .sort((a, b) => a.id - b.id)

    spacing: Theme.spacing.sm

    // Vai pro workspace vizinho na lista (dir = +1 ou -1).
    function step(dir: int) {
        const list = root.workspaces;
        const current = list.findIndex(ws => ws.active);
        const next = list[current + dir];
        if (next)
            next.activate();
    }

    // Um Rectangle (pílula) pra cada workspace da lista.
    Repeater {
        model: root.workspaces

        delegate: Rectangle {
            id: pill

            // O Repeater entrega cada item da lista como "modelData".
            required property HyprlandWorkspace modelData

            readonly property bool isActive: modelData.active
            readonly property bool hasWindows: modelData.toplevels.values.length > 0
            readonly property bool hovered: mouseArea.containsMouse

            implicitHeight: root.pillSize
            implicitWidth: isActive ? root.activePillWidth : root.pillSize
            radius: height / 2

            // Prioridade: urgente > ativo > hover > com janelas > vazio
            color: {
                if (modelData.urgent) return Theme.colors.error;
                if (isActive) return Theme.colors.primary;
                if (hovered) return Theme.colors.hover;
                if (hasWindows) return Theme.colors.surfaceVariantText;
                return Theme.colors.outline;
            }

            Behavior on implicitWidth {
                NumberAnimation { duration: Theme.anim.normal; easing.type: Easing.OutCubic }
            }
            Behavior on color {
                ColorAnimation { duration: Theme.anim.fast }
            }

            MouseArea {
                id: mouseArea
                // Área de clique maior que a pílula (8px é pequeno pra mirar).
                anchors {
                    fill: parent
                    leftMargin: -2
                    rightMargin: -2
                    topMargin: -8
                    bottomMargin: -8
                }
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: pill.modelData.activate()
            }
        }
    }

    // Rolagem: acumula o "delta" pra touchpad não pular 10 workspaces de uma vez.
    // Uma volta de rodinha de mouse = 120.
    property real wheelAccum: 0

    WheelHandler {
        onWheel: event => {
            root.wheelAccum += event.angleDelta.y;
            if (Math.abs(root.wheelAccum) >= 120) {
                root.step(root.wheelAccum > 0 ? 1 : -1);
                root.wheelAccum = 0;
            }
        }
    }
}
