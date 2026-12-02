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

// --- radius: rounded corners slider + presets ---
PageRow {
    id: corners
    body: cornersBody

    ColumnLayout {
        id: cornersBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.sm

        RowHeader { row: corners.row }

        LevelControl {
            canMute: false
            value: Preferences.radius / Preferences.maxRadius
            valueText: I18n.t("%1 px", Preferences.radius)
            onMoved: v => Preferences.setRadius(v * Preferences.maxRadius)
        }

        RowLayout {
            spacing: Theme.spacing.xs
            Repeater {
                model: [
                    { px: 0, label: I18n.t("Reto") },
                    { px: 12, label: I18n.t("Padrão") },
                    { px: 20, label: I18n.t("Bem redondo") }
                ]
                PillButton {
                    required property var modelData
                    text: modelData.label
                    onClicked: Preferences.setRadius(modelData.px)
                }
            }
        }

        // A sample of every corner size, so the effect shows right here
        RowLayout {
            Layout.topMargin: Theme.spacing.sm
            spacing: Theme.spacing.md
            Repeater {
                model: [Theme.radius.sm, Theme.radius.md, Theme.radius.lg]
                Rectangle {
                    required property int modelData
                    implicitWidth: 48
                    implicitHeight: 32
                    radius: modelData
                    color: Theme.colors.surfaceVariant
                    border.width: 1
                    border.color: Qt.alpha(Theme.colors.primary, 0.5)
                }
            }
            Rectangle {
                implicitWidth: 64
                implicitHeight: 24
                radius: Theme.radius.pill(height)
                color: Qt.alpha(Theme.colors.primary, 0.2)
                border.width: 1
                border.color: Theme.colors.primary
            }
        }
    }
}
