import QtQuick
import qs.theme
import qs.components

Item {
    id: root

    property string text
    property real maxWidth: 200
    property bool scrolling: true
    property alias bold: label.bold
    property alias color: label.color
    property real speed: 40
    property int pause: 1500

    readonly property real overflow: label.implicitWidth - width
    readonly property bool moving: scrolling && overflow > 0 && visible

    clip: true
    implicitWidth: Math.min(label.implicitWidth, maxWidth)
    implicitHeight: label.implicitHeight

    BarText {
        id: label
        text: root.text
        anchors.verticalCenter: parent.verticalCenter
        width: root.moving ? implicitWidth : root.width
        elide: Text.ElideRight
    }

    SequentialAnimation {
        id: marquee
        running: root.moving
        loops: Animation.Infinite

        PauseAnimation { duration: root.pause }
        NumberAnimation {
            target: label; property: "x"
            to: -root.overflow
            duration: Math.max(0, root.overflow) / root.speed * 1000
        }
        PauseAnimation { duration: root.pause }
        Anim {
            target: label; property: "x"
            to: 0
            duration: Theme.anim.slow
        }

        onRunningChanged: if (!running) label.x = 0
    }
    onTextChanged: if (marquee.running) marquee.restart()
}
