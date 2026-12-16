import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher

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
            HintText {
                text: I18n.t("neutra ← → quente")
            }
        }

        LevelControl {
            canMute: false
            step: 250 / temp.range
            value: (NightLight.maxTemperature - NightLight.settings.temperature) / temp.range
            valueText: NightLight.neutral ? I18n.t("neutra") : NightLight.settings.temperature + "K"
            onMoved: v => NightLight.setTemperature(NightLight.maxTemperature - v * temp.range)
        }
    }
}
