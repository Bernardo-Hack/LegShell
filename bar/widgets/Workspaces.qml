import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.theme
import qs.components

// Hyprland workspaces that belong to THIS bar's monitor.
//   - long pill = active workspace on the monitor
//   - click = go to the workspace
//   - mouse scroll = next/previous (up = next, same as your binds)
Capsule {
    id: root

    // The bar passes its screen in here (each monitor has its own bar).
    required property ShellScreen screen

    // Pill sizes (Noctalia: active = 2.5x the inactive one)
    readonly property int pillSize: 8
    readonly property int activePillWidth: pillSize * 2.5

    // The Hyprland monitor that matches this screen.
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)

    // Reactive list: when a workspace is created/destroyed/changes monitor,
    // this is recalculated automatically and the Repeater updates.
    // id > 0 drops the special workspaces (scratchpad has a negative id).
    readonly property var workspaces: Hyprland.workspaces.values
        .filter(ws => ws.id > 0 && ws.monitor === root.monitor)
        .sort((a, b) => a.id - b.id)

    spacing: Theme.spacing.sm

    // Go to the neighboring workspace in the list (dir = +1 or -1).
    function step(dir: int) {
        const list = root.workspaces;
        const current = list.findIndex(ws => ws.active);
        const next = list[current + dir];
        if (next)
            next.activate();
    }

    // One Rectangle (pill) for each workspace in the list.
    Repeater {
        model: root.workspaces

        delegate: Rectangle {
            id: pill

            // The Repeater hands each list item over as "modelData".
            required property HyprlandWorkspace modelData

            readonly property bool isActive: modelData.active
            readonly property bool hasWindows: modelData.toplevels.values.length > 0
            readonly property bool hovered: mouseArea.containsMouse

            implicitHeight: root.pillSize
            implicitWidth: isActive ? root.activePillWidth : root.pillSize
            radius: Theme.radius.pill(height)

            // Priority: urgent > active > hover > has windows > empty
            color: {
                if (modelData.urgent) return Theme.colors.error;
                if (isActive) return Theme.colors.primary;
                if (hovered) return Theme.colors.hover;
                if (hasWindows) return Theme.colors.surfaceVariantText;
                return Theme.colors.outline;
            }

            Behavior on implicitWidth {
                NumberAnimation { duration: Theme.anim.normal; easing.type: Easing.OutCubic }
            }
            Behavior on color {
                ColorAnimation { duration: Theme.anim.fast }
            }

            MouseArea {
                id: mouseArea
                // Click area bigger than the pill (8px is hard to aim at).
                anchors {
                    fill: parent
                    leftMargin: -2
                    rightMargin: -2
                    topMargin: -8
                    bottomMargin: -8
                }
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: pill.modelData.activate()
            }
        }
    }

    // Scrolling: accumulate the "delta" so a touchpad doesn't skip 10 workspaces at once.
    // One mouse wheel notch = 120.
    property real wheelAccum: 0

    WheelHandler {
        onWheel: event => {
            root.wheelAccum += event.angleDelta.y;
            if (Math.abs(root.wheelAccum) >= 120) {
                root.step(root.wheelAccum > 0 ? 1 : -1);
                root.wheelAccum = 0;
            }
        }
    }
}
