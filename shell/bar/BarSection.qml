import QtQuick
import QtQuick.Layouts
import qs.theme

GridLayout {
    id: section
    required property var bar
    required property string name
    flow: bar.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
    rowSpacing: Theme.spacing.md
    columnSpacing: Theme.spacing.md

    Repeater {
        model: section.bar.chunks(section.name)
        BarChunk {
            required property var modelData
            Layout.alignment: Qt.AlignCenter
            widgets: modelData.widgets
            grouped: modelData.grouped
            screen: section.bar.screen
            vertical: section.bar.vertical
            visible: wanted
        }
    }
}
