import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher


PageRow {
    id: time
    body: timeBody

    RowLayout {
        id: timeBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.sm

        Icon { name: time.row?.icon ?? ""; size: 16; color: Theme.colors.surfaceVariantText }
        BarText { Layout.fillWidth: true; text: time.row?.title ?? "" }
        // ± go through the provider (adjustRow, like ←/→): the night light's
        // schedule, the automatic theme's hours...
        IconButton {
            icon: "minus"
            onClicked: time.provider.adjustRow(time.row, -1)
        }
        BarText {
            Layout.preferredWidth: 48
            horizontalAlignment: Text.AlignHCenter
            text: time.row?.text ?? ""
            font.pixelSize: Theme.font.size.large
        }
        IconButton {
            icon: "plus"
            onClicked: time.provider.adjustRow(time.row, 1)
        }
    }
}
