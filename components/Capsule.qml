import QtQuick
import QtQuick.Layouts
import qs.theme

// "Pill" with a background that groups items side by side.
//
//   Capsule {
//       Icon { name: "cpu" }
//       Text { text: "42%" }
//   }
Rectangle {
    id: root

    // Everything you put inside the Capsule goes into the RowLayout.
    default property alias content: row.data
    property alias spacing: row.spacing
    property int padding: Theme.spacing.md

    // Size comes from the content + padding on the sides.
    implicitWidth: row.implicitWidth + padding * 2
    implicitHeight: Theme.bar.itemHeight

    radius: Theme.radius.pill(height)
    color: Theme.colors.surfaceVariant

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacing.sm
    }
}
