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

// --- brightness: one monitor ---
PageRow {
    id: bright
    body: brightBody
    readonly property var monitor: Brightness.find(row?.connector ?? "")

    ColumnLayout {
        id: brightBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.sm

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm

            Icon { name: "monitor"; size: 16; color: Theme.colors.surfaceVariantText }
            BarText { text: bright.row?.connector ?? "" }
            BarText {
                Layout.fillWidth: true
                text: bright.row?.model ?? ""
                bold: false
                elide: Text.ElideRight
                font.pixelSize: Theme.font.size.small
                color: Theme.colors.surfaceVariantText
            }
            BarText {
                visible: !(bright.monitor?.ready ?? false)
                text: I18n.t("lendo…")
                bold: false
                font.pixelSize: Theme.font.size.small
                color: Theme.colors.outline
            }
        }

        LevelControl {
            canMute: false
            enabled: bright.monitor?.ready ?? false
            value: bright.monitor ? bright.monitor.value / bright.monitor.max : 0
            onMoved: v => Brightness.set(bright.row.connector, v * bright.monitor.max)
        }

        // Quick presets for this monitor
        RowLayout {
            spacing: Theme.spacing.xs
            Repeater {
                model: [0, 25, 50, 75, 100]
                PillButton {
                    required property int modelData
                    text: modelData + "%"
                    onClicked: Brightness.set(bright.row.connector, modelData * bright.monitor.max / 100)
                }
            }
        }
    }
}
