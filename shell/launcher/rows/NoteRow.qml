import QtQuick
import qs.theme
import qs.components

BarText {
    property var row
    property int rowIndex
    text: row?.title ?? ""
    bold: false
    wrapMode: Text.Wrap
    color: Theme.colors.surfaceVariantText
}
