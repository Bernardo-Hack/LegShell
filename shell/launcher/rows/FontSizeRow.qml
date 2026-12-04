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

// --- fontsize: text size slider + presets ---
PageRow {
    id: sizeItem
    body: sizeBody

    ColumnLayout {
        id: sizeBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.sm

        LevelControl {
            canMute: false
            value: (Preferences.fontSize - Preferences.minFontSize) / (Preferences.maxFontSize - Preferences.minFontSize)
            valueText: I18n.t("%1 px", Preferences.fontSize)
            onMoved: v => Preferences.setFontSize(Preferences.minFontSize + v * (Preferences.maxFontSize - Preferences.minFontSize))
        }

        RowLayout {
            spacing: Theme.spacing.xs
            Repeater {
                model: [
                    { px: 11, label: I18n.t("Pequeno") },
                    { px: 12, label: I18n.t("Padrão") },
                    { px: 14, label: I18n.t("Grande") }
                ]
                PillButton {
                    required property var modelData
                    text: modelData.label
                    accent: Preferences.fontSize === modelData.px ? Theme.colors.primary : Theme.colors.surfaceVariantText
                    onClicked: Preferences.setFontSize(modelData.px)
                }
            }
        }
    }
}
