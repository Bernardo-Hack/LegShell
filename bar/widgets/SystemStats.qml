import QtQuick
import qs.theme
import qs.components
import qs.services

// Cápsula com uso da CPU, uso da GPU e RAM usada.
// Os valores ficam vermelhos quando passam do limite.
Capsule {
    id: root

    spacing: Theme.spacing.md

    // Um "componente inline": um mini-componente que só existe neste arquivo.
    // Evita repetir Icon + Text pra cada indicador.
    component Stat: Row {
        property string icon
        property string value
        property bool warning: false

        spacing: Theme.spacing.sm

        Icon {
            name: parent.icon
            size: 14
            color: parent.warning ? Theme.colors.error : Theme.colors.primary
            anchors.verticalCenter: parent.verticalCenter
        }

        BarText {
            text: parent.value
            color: parent.warning ? Theme.colors.error : Theme.colors.surfaceText
            font.family: Theme.font.family // Noto Sans: algarismos têm a mesma largura (tabulares)
            font.pixelSize: Theme.font.size.small
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Stat {
        icon: "cpu"
        // padStart(2, "0"): 3 vira "03", assim a largura não muda de 9% pra 10%
        value: `${String(Math.round(SysInfo.cpuUsage * 100)).padStart(2, "0")}%`
        warning: SysInfo.cpuUsage >= 0.9
    }

    Stat {
        icon: "gpu"
        visible: SysInfo.hasGpu
        value: `${String(Math.round(SysInfo.gpuUsage * 100)).padStart(2, "0")}%`
        warning: SysInfo.gpuUsage >= 0.9
    }

    Stat {
        icon: "memory-stick"
        value: `${SysInfo.memUsed.toFixed(1)}G`
        warning: SysInfo.memTotal > 0 && SysInfo.memUsed / SysInfo.memTotal >= 0.9
    }
}
