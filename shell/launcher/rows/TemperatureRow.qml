import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher
import qs.launcher.rows

// --- temperature: night light color (warm ← → cold) ---
PageRow {
    id: temp
    body: tempBody

    readonly property real range: NightLight.maxTemperature - NightLight.minTemperature

    ColumnLayout {
        id: tempBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.sm

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm
            Icon { name: "thermometer"; size: 16; color: Theme.colors.surfaceVariantText }
            BarText { Layout.fillWidth: true; text: I18n.t("Temperatura") }
            BarText {
                text: I18n.t("quente ← → frio")
                bold: false
                font.pixelSize: Theme.font.size.small
                color: Theme.colors.outline
            }
        }

        LevelControl {
            canMute: false
            value: (NightLight.settings.temperature - NightLight.minTemperature) / temp.range
            valueText: NightLight.settings.temperature + "K"
            onMoved: v => NightLight.setTemperature(NightLight.minTemperature + v * temp.range)
        }
    }
}
