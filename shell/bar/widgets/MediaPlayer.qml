import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.theme
import qs.components
import qs.services
import "../../config/TimeUtil.js" as TimeUtil

// Currently playing media: the play/pause state and the cover as a spinning
// record (it stops where it is while paused), its rim filling up as the
// song plays. "Artist — title" is in its floating hint (tip: BarWidget shows
// it with the mouse over the widget). Hidden when no player is open.
//   click = play/pause   |   right click = next   |   middle click = previous
//   scroll up/down = 5 s forward/back   |   Shift+scroll up/down = next/previous track
// (Looks like BarItem, but with its own content.)
Rectangle {
    id: root

    // Only shown when it has something to show (the bar reads it:
    // bar/BarWidget.qml)
    readonly property bool wanted: Media.hasPlayer && Media.label !== ""

    readonly property var player: Media.player

    // Floating hint: the song, and how far into it
    readonly property string tip: Media.label
        + (hasLength ? `\n${TimeUtil.duration(player.position)} / ${TimeUtil.duration(player.length)}` : "")
    readonly property bool hovered: mouseArea.containsMouse

    implicitHeight: Theme.bar.itemHeight
    implicitWidth: row.implicitWidth + Theme.spacing.md * 2
    radius: Theme.radius.pill(height)
    color: hovered ? Theme.colors.surfaceVariant : Qt.alpha(Theme.colors.surfaceVariant, 0)
    Behavior on color { ColorAnim { duration: Theme.anim.fast } }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacing.sm

        Icon {
            name: Media.isPlaying ? "play" : "pause"
            color: Theme.colors.secondary
        }

        // ===== The record =====
        // The cover cut round, with a hole in the middle; turns while playing
        // and stays at its angle while paused. No cover: a plain record.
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
                        // Decoded at the size it's shown (×2 for HiDPI), not the full cover
                        sourceSize: Qt.size(record.size * 2, record.size * 2)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: false   // a new song with the same file name (some players reuse it)
                    }
                    Icon {
                        anchors.centerIn: parent
                        visible: cover.status !== Image.Ready
                        name: "disc-3"
                        size: record.size - 4
                        color: Theme.colors.surfaceVariantText
                    }
                }
                // The rim and the hole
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

            // (turned by a timer: "The record turning", below)

            // How far into the song: an arc over the rim, from the top,
            // clockwise (doesn't turn with the record). No length known: none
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

    // ===== The record turning =====
    // In steps, 10 times a second, not a 60 fps animation: each step redraws
    // the whole bar (each monitor's). Measured with music playing (shell CPU,
    // 2 monitors): 60 fps 7.3%, 20 steps/s 4%, 10 steps/s 2.5%, still 0.8%.
    // One turn every 6 s (6° a step); paused, it stays where it is. Off while
    // the widget is hidden.
    Timer {
        running: root.visible && Media.isPlaying
        interval: 100
        repeat: true
        onTriggered: disc.rotation = (disc.rotation + 6) % 360
    }

    // How far into the song (the arc around the record)
    readonly property bool hasLength: (player?.lengthSupported ?? false) && player.length > 0
    readonly property real progress: hasLength ? Math.max(0, Math.min(1, player.position / player.length)) : 0
    // MPRIS doesn't tell when the position moves on: ask every second while
    // playing (positionChanged() makes the bindings read player.position again)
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

        // Same accumulator as BarItem: 120 = one wheel "click"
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

    // Is Shift held? The bar never has the keyboard focus, and on Wayland only
    // the focused window is told about Shift/Ctrl — so Qt always says "no" here.
    // Hyprland knows: ask it (hl.is_key_down). "hyprctl eval" only prints "ok",
    // so the answer comes back as an error message: "error: true" / "error: false".
    // The scroll steps wait in pendingSteps while it answers (a few ms).
    property int pendingSteps: 0
    function scrolled(steps: int) {
        pendingSteps += steps;
        if (!shiftCheck.running) shiftCheck.running = true;
    }
    Process {
        id: shiftCheck
        command: ["hyprctl", "eval", 'error(tostring(hl.is_key_down("Shift_L") or hl.is_key_down("Shift_R")), 0)']
        // Steps that came in after the answer was read: ask again for them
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

        // Tracks: one per scroll, then a short pause, so a fast spin of the wheel
        // (or a touchpad swipe, many small steps) doesn't skip several songs.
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
