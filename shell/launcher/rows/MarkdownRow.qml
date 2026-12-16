import QtQuick
import qs.theme
import qs.components

Text {
    property var row
    property int rowIndex
    leftPadding: Theme.spacing.md
    rightPadding: Theme.spacing.md
    text: row?.text ?? ""
    textFormat: Text.MarkdownText
    wrapMode: Text.Wrap
    color: Theme.colors.surfaceVariantText
    linkColor: Theme.colors.primary
    font.family: Theme.font.family
    font.pixelSize: Theme.font.size.normal
    onLinkActivated: link => Qt.openUrlExternally(link)

    HoverHandler {
        cursorShape: parent.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor
    }
}
