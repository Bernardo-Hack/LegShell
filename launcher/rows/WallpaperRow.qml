import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher

// --- wallpaper: thumbnail + name ---
PageRow {
    id: wall
    body: wallBody
    clickable: true
    onActivated: wall.provider.useRow(wall.row, false)

    RowLayout {
        id: wallBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.md

        Rectangle {
            implicitWidth: 96
            implicitHeight: 54
            radius: Theme.radius.sm
            color: Theme.colors.surfaceVariant
            clip: true

            Image {
                anchors.fill: parent
                source: wall.row ? "file://" + wall.row.path : ""
                // Decode small (a 5K image would otherwise take ~60MB each)
                sourceSize: Qt.size(192, 108)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }

        BarText {
            Layout.fillWidth: true
            text: wall.row?.name ?? ""
            elide: Text.ElideRight
        }
        Icon {
            visible: wall.row?.active ?? false
            name: "circle-check"
            size: 16
            color: Theme.colors.primary
        }
    }
}
