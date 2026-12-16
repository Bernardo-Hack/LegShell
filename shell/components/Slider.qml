import QtQuick
import qs.theme

// Horizontal slider, 0.0 to 1.0.
//   click / drag = jump to that point     mouse wheel = ±step per notch
//   (a notch is 120 of angleDelta: smooth-scrolling mice and touchpads send it
//   in smaller pieces, which are added up instead of each counting as a step)
//
// It does NOT change "value" by itself: it emits moved(newValue) and whoever
// uses it decides (e.g. Audio.setVolume). That way "value" stays a binding to
// the real state — if the volume changes elsewhere (pavucontrol, keyboard),
// the slider follows.
Item {
    id: root

    property real value: 0          // 0.0 to 1.0
    property real step: 0.05        // mouse wheel, per notch
    property real wheelAccum: 0
    property color color: Theme.colors.primary
    property bool muted: false      // greyed out (e.g. muted volume)

    signal moved(real value)

    implicitHeight: 20
    implicitWidth: 200

    readonly property real shown: Math.max(0, Math.min(1, value))

    function emitAt(x: real) {
        moved(Math.max(0, Math.min(1, x / width)));
    }

    // Track
    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: Theme.radius.pill(height)
        color: Theme.colors.surfaceVariant

        // Fill
        Rectangle {
            width: parent.width * root.shown
            height: parent.height
            radius: parent.radius
            color: root.muted ? Theme.colors.outline : root.color
            Behavior on width { Anim { duration: Theme.anim.fast } }
        }
    }

    // Handle
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: root.width * root.shown - width / 2
        width: mouse.pressed || mouse.containsMouse ? 16 : 12
        height: width
        radius: width / 2
        color: root.muted ? Theme.colors.outline : root.color
        border.width: 2
        border.color: Theme.colors.surface
        Behavior on x { enabled: !mouse.pressed; Anim { duration: Theme.anim.fast } }
        Behavior on width { Anim { duration: Theme.anim.fast } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -4   // a bit easier to grab
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: e => root.emitAt(e.x - 4)
        onPositionChanged: e => { if (pressed) root.emitAt(e.x - 4); }
        onWheel: e => {
            root.wheelAccum += e.angleDelta.y;
            const notches = Math.trunc(root.wheelAccum / 120);
            if (notches === 0) return;
            root.wheelAccum -= notches * 120;
            root.moved(Math.max(0, Math.min(1, root.value + notches * root.step)));
        }
    }
}
