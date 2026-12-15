import QtQuick
import qs.theme
import qs.components
import qs.bar.parts

Capsule {
    id: chunk

    property var widgets: []
    property bool grouped: false
    property var screen: null

    property int shownCount: 0
    readonly property bool wanted: shownCount > 0
    function recount() {
        let n = 0;
        for (let i = 0; i < slots.count; i++) if (slots.itemAt(i)?.wanted) n++;
        shownCount = n;
    }

    color: grouped ? Theme.colors.surfaceVariant : "transparent"
    padding: grouped ? Theme.spacing.xs : 0
    spacing: 0

    Repeater {
        id: slots
        model: chunk.widgets
        onItemAdded: Qt.callLater(chunk.recount)
        onItemRemoved: Qt.callLater(chunk.recount)

        BarWidget {
            required property string modelData
            widget: modelData
            screen: chunk.screen
            vertical: chunk.vertical
            onWantedChanged: chunk.recount()
        }
    }
}
