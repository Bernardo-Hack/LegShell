import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher

// --- font: its name written in it ---
// row: { name, active, isDefault }
PageRow {
    id: fontItem
    body: fontBody
    clickable: true
    onActivated: fontItem.provider.useRow(fontItem.row, false)

    RowLayout {
        id: fontBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.md

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                Layout.fillWidth: true
                text: fontItem.row?.name ?? ""
                font.family: fontItem.row?.name ?? ""
                font.pixelSize: Theme.font.size.large
                color: Theme.colors.surfaceText
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                text: "Aa Bb Cc 0123 · ção"
                font.family: fontItem.row?.name ?? ""
                font.pixelSize: Theme.font.size.small
                color: Theme.colors.surfaceVariantText
                elide: Text.ElideRight
            }
        }
        BarText {
            visible: fontItem.row?.isDefault ?? false
            text: I18n.t("padrão")
            bold: false
            font.pixelSize: Theme.font.size.small
            color: Theme.colors.outline
        }
        Icon {
            visible: fontItem.row?.active ?? false
            name: "circle-check"
            size: 16
            color: Theme.colors.primary
        }
    }
}
