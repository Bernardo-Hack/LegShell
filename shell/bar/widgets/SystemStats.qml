import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.bar.parts

Capsule {
    id: root

    readonly property string tip: [
        I18n.t("Processador: %1%", Math.round(SysInfo.cpuUsage * 100)) + (SysInfo.cpuTemp > 0 ? ` · ${Math.round(SysInfo.cpuTemp)} °C` : ""),
        SysInfo.hasGpu ? I18n.t("Placa de vídeo: %1%", Math.round(SysInfo.gpuUsage * 100)) : "",
        I18n.t("Memória: %1 de %2 GiB", gib(SysInfo.memUsed), gib(SysInfo.memTotal))
    ].filter(t => t).join("\n")
    function gib(value: real): string { return value.toLocaleString(Qt.locale(I18n.locale), "f", 1); }

    spacing: Theme.spacing.md

    component Stat: Grid {
        id: stat
        property string icon
        property string value
        property bool warning: false
        property bool stacked: false

        columns: stacked ? 1 : 2
        spacing: stacked ? 0 : Theme.spacing.sm
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter

        Icon {
            name: stat.icon
            size: 14
            color: stat.warning ? Theme.colors.error : Theme.colors.primary
        }

        BarText {
            text: stat.value
            color: stat.warning ? Theme.colors.error : Theme.colors.surfaceText
            font.family: Theme.font.family
            font.pixelSize: Theme.font.size.small
        }
    }

    Stat {
        stacked: root.vertical
        icon: "cpu"
        value: `${String(Math.round(SysInfo.cpuUsage * 100)).padStart(2, "0")}%`
        warning: SysInfo.cpuUsage >= 0.9
    }

    Stat {
        stacked: root.vertical
        icon: "gpu"
        visible: SysInfo.hasGpu
        value: `${String(Math.round(SysInfo.gpuUsage * 100)).padStart(2, "0")}%`
        warning: SysInfo.gpuUsage >= 0.9
    }

    Stat {
        stacked: root.vertical
        icon: "memory-stick"
        value: `${SysInfo.memUsed.toFixed(1)}G`
        warning: SysInfo.memTotal > 0 && SysInfo.memUsed / SysInfo.memTotal >= 0.9
    }
}
