import QtQuick
import qs.theme
import qs.components

BarText {
    property var row
    property int rowIndex
    topPadding: Theme.spacing.md
    leftPadding: Theme.spacing.sm
    text: (row?.title ?? "").toUpperCase()
    font.pixelSize: Theme.font.size.small
    font.letterSpacing: 1
    color: Theme.colors.outline
}
