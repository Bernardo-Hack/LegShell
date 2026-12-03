import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components

// "Pill" with a background that groups items side by side.
//
//   Capsule {
//       Icon { name: "cpu" }
//       Text { text: "42%" }
//   }
//
//   Capsule {                          // clickable: tints on hover, hand cursor
//       clickable: true
//       onClicked: mouse => popup.toggle(this)
//       ...
//   }
Rectangle {
    id: root

    // Everything you put inside the Capsule goes into the RowLayout.
    default property alias content: row.data
    property alias spacing: row.spacing
    property int padding: Theme.spacing.md

    property bool clickable: false
    readonly property bool hovered: mouse.containsMouse
    signal clicked(var mouse)

    // Size comes from the content + padding on the sides.
    implicitWidth: row.implicitWidth + padding * 2
    implicitHeight: Theme.bar.itemHeight

    radius: Theme.radius.pill(height)
    color: clickable && hovered ? Qt.alpha(Theme.colors.primary, 0.18) : Theme.colors.surfaceVariant
    Behavior on color { ColorAnim { duration: Theme.anim.fast } }

    // Declared before the row: under the content (which doesn't take clicks)
    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.clickable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: event => root.clicked(event)
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacing.sm
    }
}
