import QtQuick
import qs.theme
import qs.components

// One line of text up to maxWidth: longer, it's cut with "…", or — while
// "scrolling" — it scrolls back and forth (a marquee).
//
//   MarqueeText { text: title; maxWidth: 300; scrolling: hover.hovered } // only on hover
//
// Scrolls only when it doesn't fit (and while visible): a short text costs nothing.
// While it scrolls, the whole window it's in redraws every frame (the bar:
// all of it, ~7% CPU with two monitors): fine for a moment, on hover — not
// for something always on.
Item {
    id: root

    property string text
    property real maxWidth: 200
    property bool scrolling: true
    property alias bold: label.bold
    property alias color: label.color
    // px per second, and the wait (ms) at each end
    property real speed: 40
    property int pause: 1500

    // How much doesn't fit
    readonly property real overflow: label.implicitWidth - width
    // Scrolling now
    readonly property bool moving: scrolling && overflow > 0 && visible

    clip: true
    implicitWidth: Math.min(label.implicitWidth, maxWidth)
    implicitHeight: label.implicitHeight

    BarText {
        id: label
        text: root.text
        anchors.verticalCenter: parent.verticalCenter
        // Not scrolling: the box's width + "…". Scrolling: the whole text
        width: root.moving ? implicitWidth : root.width
        elide: Text.ElideRight
    }

    // Wait → scroll to the end → wait → back to the start, again and again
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

        // Stopped mid-scroll: back to the start
        onRunningChanged: if (!running) label.x = 0
    }
    // Another text (next song): from the start
    onTextChanged: if (marquee.running) marquee.restart()
}
