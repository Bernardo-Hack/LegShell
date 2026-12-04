import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.bar.parts

// Capsule with CPU usage, GPU usage and used RAM.
// Values turn red when they go over the limit.
Capsule {
    id: root

    // Floating hint (BarWidget shows it with the mouse over the widget)
    readonly property string tip: [
        I18n.t("Processador: %1%", Math.round(SysInfo.cpuUsage * 100)) + (SysInfo.cpuTemp > 0 ? ` · ${Math.round(SysInfo.cpuTemp)} °C` : ""),
        SysInfo.hasGpu ? I18n.t("Placa de vídeo: %1%", Math.round(SysInfo.gpuUsage * 100)) : "",
        I18n.t("Memória: %1 de %2 GiB", gib(SysInfo.memUsed), gib(SysInfo.memTotal))
    ].filter(t => t).join("\n")
    // 16.4 → "16,4" in Portuguese
    function gib(value: real): string { return value.toLocaleString(Qt.locale(I18n.locale), "f", 1); }

    spacing: Theme.spacing.md

    // An "inline component": a mini component that only exists in this file.
    // Avoids repeating Icon + Text for each indicator.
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
            font.family: Theme.font.family // Noto Sans: digits all have the same width (tabular)
            font.pixelSize: Theme.font.size.small
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Stat {
        icon: "cpu"
        // padStart(2, "0"): 3 becomes "03", so the width doesn't change from 9% to 10%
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
