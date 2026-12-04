import QtQuick
import qs.theme
import qs.components
import qs.bar.parts

// A piece of a bar section: one widget, or a run of small icon widgets side
// by side (notifications, network, volume, keep awake) sharing one capsule.
// Bar.qml cuts each section of the monitor's Preferences.barLayoutOf into these.
//
//   BarChunk { widgets: ["notifications", "network", "volume"]; grouped: true; screen: window.screen }
Capsule {
    id: chunk

    property var widgets: []
    property bool grouped: false
    property var screen: null

    // Shown while one of its widgets is (the bar reads it, like BarWidget's)
    property int shownCount: 0
    readonly property bool wanted: shownCount > 0
    function recount() {
        let n = 0;
        for (let i = 0; i < slots.count; i++) if (slots.itemAt(i)?.wanted) n++;
        shownCount = n;
    }

    // Not grouped: just the widget (no capsule of its own)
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
            onWantedChanged: chunk.recount()
        }
    }
}
