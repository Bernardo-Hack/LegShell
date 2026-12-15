import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.theme
import qs.components
import qs.services
import "../../config/TimeUtil.js" as TimeUtil

Rectangle {
    id: root

    readonly property bool wanted: Media.hasPlayer && Media.label !== ""

    readonly property var player: Media.player

    readonly property string tip: Media.label
        + (hasLength ? `\n${TimeUtil.duration(player.position)} / ${TimeUtil.duration(player.length)}` : "")
    readonly property bool hovered: mouseArea.containsMouse
    property bool vertical: false

    implicitHeight: Theme.bar.itemHeight
    implicitWidth: row.implicitWidth + (vertical ? Theme.spacing.xs : Theme.spacing.md) * 2
    radius: Theme.radius.pill(height)
    color: hovered ? Theme.colors.surfaceVariant : Qt.alpha(Theme.colors.surfaceVariant, 0)
    Behavior on color { ColorAnim { duration: Theme.anim.fast } }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacing.sm

        Icon {
            visible: !root.vertical
            name: Media.isPlaying ? "play" : "pause"
            color: Theme.colors.secondary
        }

        Item {
            id: record
            readonly property int size: Theme.bar.itemHeight - 2
            implicitWidth: size
            implicitHeight: size

            Item {
                id: disc
                anchors.fill: parent

                ClippingRectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Theme.colors.surfaceVariant

                    Image {
                        id: cover
                        anchors.fill: parent
                        source: Media.artUrl
                        sourceSize: Qt.size(record.size * 2, record.size * 2)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: false
                    }
                    Icon {
                        anchors.centerIn: parent
                        visible: cover.status !== Image.Ready
                        name: "disc-3"
                        size: record.size - 4
                        color: Theme.colors.surfaceVariantText
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.alpha(Theme.colors.outline, 0.6)
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: 5
                    height: 5
                    radius: 2.5
                    visible: cover.status === Image.Ready
                    color: Theme.colors.panel
                    border.width: 1
                    border.color: Qt.alpha(Theme.colors.outline, 0.6)
                }
            }

            Shape {
                anchors.fill: parent
                visible: root.hasLength
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: Theme.colors.secondary
                    strokeWidth: 2
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathAngleArc {
                        centerX: record.size / 2
                        centerY: record.size / 2
                        radiusX: record.size / 2 - 1
                        radiusY: record.size / 2 - 1
                        startAngle: -90
                        sweepAngle: 360 * root.progress
                    }
                }
            }
        }
    }

    Timer {
        running: root.visible && Media.isPlaying
        interval: 100
        repeat: true
        onTriggered: disc.rotation = (disc.rotation + 6) % 360
    }

    readonly property bool hasLength: (player?.lengthSupported ?? false) && player.length > 0
    readonly property real progress: hasLength ? Math.max(0, Math.min(1, player.position / player.length)) : 0
    Timer {
        running: root.visible && Media.isPlaying && root.hasLength
        interval: 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.player?.positionChanged()
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) Media.next();
            else if (mouse.button === Qt.MiddleButton) Media.previous();
            else Media.togglePlaying();
        }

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

    property int pendingSteps: 0
    function scrolled(steps: int) {
        pendingSteps += steps;
        if (!shiftCheck.running) shiftCheck.running = true;
    }
    Process {
        id: shiftCheck
        command: ["hyprctl", "eval", 'error(tostring(hl.is_key_down("Shift_L") or hl.is_key_down("Shift_R")), 0)']
        onExited: if (root.pendingSteps !== 0) running = true
        stdout: StdioCollector {
            onStreamFinished: {
                const steps = root.pendingSteps;
                root.pendingSteps = 0;
                root.scrollMedia(steps, text.includes("true"));
            }
        }
    }

    function scrollMedia(steps: int, shift: bool) {
        if (steps === 0) return;
        if (!shift) return Media.seek(steps * 5);

        if (trackPause.running) return;
        if (steps > 0) Media.next();
        else Media.previous();
        trackPause.start();
    }
    Timer {
        id: trackPause
        interval: 400
    }
}
