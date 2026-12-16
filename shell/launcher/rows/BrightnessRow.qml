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

PageRow {
    id: bright
    body: brightBody
    readonly property var monitor: Brightness.find(row?.connector ?? "")
    readonly property bool ready: monitor?.ready ?? false
    readonly property int percent: ready ? Math.round(monitor.value * 100 / monitor.max) : 0

    color: focused ? Theme.colors.surfaceVariant : Qt.alpha(Theme.colors.surfaceVariant, 0.5)
    border.width: focused ? 2 : 0
    border.color: Theme.colors.surfaceText

    WheelStep {
        enabled: bright.ready
        onStepped: step => bright.provider.adjustRow(bright.row, step)
    }

    ColumnLayout {
        id: brightBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.xs

        LevelRing {
            Layout.alignment: Qt.AlignHCenter
            active: bright.ready
            value: bright.percent / 100
            icon: "sun"
            text: bright.ready ? bright.percent + "%" : "…"
        }

        BarText {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacing.xs
            horizontalAlignment: Text.AlignHCenter
            text: bright.row?.connector ?? ""
            elide: Text.ElideRight
        }
        BarText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: bright.ready ? (bright.row?.model ?? "") : I18n.t("lendo…")
            bold: false
            elide: Text.ElideRight
            font.pixelSize: Theme.font.size.small
            color: Theme.colors.outline
        }

        Flow {
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: brightBody.width
            Layout.topMargin: Theme.spacing.sm
            spacing: Theme.spacing.xs
            Repeater {
                model: [0, 25, 50, 75, 100]
                PillButton {
                    required property int modelData
                    text: modelData + "%"
                    enabled: bright.ready
                    accent: bright.percent === modelData ? Theme.colors.primary : Theme.colors.surfaceVariantText
                    onClicked: Brightness.set(bright.row.connector, modelData * bright.monitor.max / 100)
                }
            }
        }
    }
}
