import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components

// Clickable bar item: icon + optional text, with hover, click and scroll.
// Base for the volume, network, media... widgets.
//
//   BarItem {
//       icon: "volume-2"
//       text: "50%"
//       onClicked: mouse => ...
//       onScrolled: steps => ...   // +1 = wheel up, -1 = wheel down
//       image: "file:///..."       // optional thumbnail between the icon and the text
//   }
Rectangle {
    id: root

    property string icon
    property string text: ""
    property color iconColor: Theme.colors.surfaceText
    property color textColor: Theme.colors.surfaceText
    property bool bold: true
    property int maxTextWidth: 250
    // Thumbnail (e.g. the song's cover). Hidden while "" or if it fails to load.
    property string image: ""

    signal clicked(var mouse)
    signal scrolled(int steps)

    readonly property bool hovered: mouseArea.containsMouse
    readonly property bool hasText: text !== ""

    // Icon only = round button. With text = pill sized to its content.
    implicitHeight: Theme.bar.itemHeight
    implicitWidth: hasText ? row.implicitWidth + Theme.spacing.md * 2 : implicitHeight
    radius: Theme.radius.pill(height)

    color: hovered ? Theme.colors.surfaceVariant : Qt.alpha(Theme.colors.surfaceVariant, 0)
    Behavior on color { ColorAnim { duration: Theme.anim.fast } }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacing.sm

        Icon {
            name: root.icon
            color: root.iconColor
        }

        // Rounded corners: ClippingRectangle cuts its content to the radius
        // (a plain Rectangle's clip only cuts to the square).
        ClippingRectangle {
            visible: root.image !== "" && thumb.status === Image.Ready
            implicitWidth: root.implicitHeight - 8
            implicitHeight: implicitWidth
            radius: Theme.radius.sm
            color: "transparent"

            Image {
                id: thumb
                anchors.fill: parent
                source: root.image
                // Decoded at the size it's shown (×2 for HiDPI), not the full cover
                sourceSize: Qt.size(parent.width * 2, parent.height * 2)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false   // a new song with the same file name (some players reuse it)
            }
        }

        BarText {
            visible: root.hasText
            text: root.text
            color: root.textColor
            bold: root.bold
            elide: Text.ElideRight
            Layout.maximumWidth: root.maxTextWidth
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: mouse => root.clicked(mouse)

        // Same accumulator as the workspaces: 120 = one wheel "click".
        property real wheelAccum: 0
        onWheel: wheel => {
            wheelAccum += wheel.angleDelta.y;
            const steps = Math.trunc(wheelAccum / 120);
            if (steps !== 0) {
                root.scrolled(steps);
                wheelAccum -= steps * 120;
            }
        }
    }
}
