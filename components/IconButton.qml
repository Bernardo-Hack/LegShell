import QtQuick
import qs.theme

// Round button with a Lucide icon and a hover effect.
//
//   IconButton {
//       icon: "power"
//       iconColor: Theme.colors.error
//       onClicked: mouse => console.log("clicked with", mouse.button)
//   }
Rectangle {
    id: root

    property alias icon: iconItem.name
    property color iconColor: Theme.colors.surfaceText
    property int iconSize: Theme.font.size.icon

    // Custom signal: whoever uses the button writes "onClicked: ..."
    signal clicked(var mouse)

    readonly property bool hovered: mouseArea.containsMouse

    implicitWidth: Theme.bar.itemHeight
    implicitHeight: Theme.bar.itemHeight
    radius: Theme.radius.pill(height)

    // Background only shows on hover. Qt.alpha(color, 0) = same color, invisible,
    // so the color animation doesn't pass through black.
    color: hovered ? Theme.colors.hover : Qt.alpha(Theme.colors.hover, 0)
    Behavior on color { ColorAnimation { duration: Theme.anim.fast } }

    Icon {
        id: iconItem
        anchors.centerIn: parent
        size: root.iconSize
        color: root.hovered ? Theme.colors.hoverText : root.iconColor
        Behavior on color { ColorAnimation { duration: Theme.anim.fast } }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: mouse => root.clicked(mouse)
    }
}
