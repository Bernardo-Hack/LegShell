import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.launcher

PageRow {
    id: section
    body: sectionBody
    clickable: true
    color: focused ? Theme.colors.surfaceVariant : Qt.alpha(Theme.colors.surfaceVariant, 0.5)
    onActivated: section.provider.useRow(section.row, false)

    RowLayout {
        id: sectionBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.md

        Icon {
            name: "chevron-right"
            size: 14
            color: Theme.colors.surfaceVariantText
            rotation: section.row?.open ? 90 : 0
            Behavior on rotation { Anim { duration: Theme.anim.fast } }
        }
        Icon {
            name: section.row?.icon ?? ""
            size: 18
            color: Theme.colors.primary
        }
        BarText { text: section.row?.title ?? "" }
        BarText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            text: section.row?.subtitle ?? ""
            bold: false
            elide: Text.ElideRight
            font.pixelSize: Theme.font.size.small
            color: Theme.colors.outline
        }
    }
}
