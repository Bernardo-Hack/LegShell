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
    id: wall
    body: wallBody
    clickable: true
    onActivated: wall.provider.useRow(wall.row, false)

    ColumnLayout {
        id: wallBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.sm }
        spacing: Theme.spacing.xs

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Math.round(width * 9 / 16)
            radius: Theme.radius.sm
            color: Theme.colors.surfaceVariant
            border.width: wall.row?.active ? 2 : 0
            border.color: Theme.colors.primary
            clip: true

            Image {
                anchors { fill: parent; margins: parent.border.width }
                source: wall.row ? "file://" + wall.row.path : ""
                sourceSize: Qt.size(256, 144)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.xs
            BarText {
                Layout.fillWidth: true
                text: wall.row?.name ?? ""
                bold: false
                elide: Text.ElideRight
                font.pixelSize: Theme.font.size.small
            }
            Icon {
                visible: wall.row?.active ?? false
                name: "circle-check"
                size: 14
                color: Theme.colors.primary
            }
        }
    }
}
