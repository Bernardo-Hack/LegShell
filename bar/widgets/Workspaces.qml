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

    // Pill sizes
    readonly property int pillSize: 8
    readonly property int activePillWidth: pillSize * 2.5

    // The Hyprland monitor that matches this screen.
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)

    // Reactive list: when a workspace is created/destroyed/changes monitor,
    // this is recalculated automatically and the Repeater updates.
    // id > 0 drops the special workspaces (scratchpad has a negative id).
    // Matched by monitor NAME, falling back to what Hyprland last reported:
    // at login the shell can learn about the workspaces before the monitors
    // exist, which leaves ws.monitor empty (and the bar empty) — see below.
    readonly property var workspaces: Hyprland.workspaces.values
        .filter(ws => ws.id > 0 && monitorName(ws) === root.monitor?.name)
        .sort((a, b) => a.id - b.id)

    function monitorName(ws): string {
        return ws.monitor?.name ?? ws.lastIpcObject?.monitor ?? "";
    }

    // Self-heal: if a workspace has no monitor (that startup race), or the
    // monitors change, ask Hyprland for the lists again. Each bar does it, but
    // it's two small requests, only in those moments.
    readonly property bool missingMonitor: Hyprland.workspaces.values.some(ws => ws.id > 0 && !ws.monitor)
    onMissingMonitorChanged: if (missingMonitor) refreshLater.restart()
    Component.onCompleted: if (missingMonitor) refreshLater.restart()

    Timer {
        id: refreshLater
        interval: 500
        onTriggered: {
            Hyprland.refreshMonitors();
            Hyprland.refreshWorkspaces();
            // Still missing (Hyprland not done starting up): try again, a few times
            if (root.missingMonitor && ++tries < 10) restart();
        }
        property int tries: 0
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (["monitoradded", "monitoraddedv2", "monitorremoved", "configreloaded"].includes(event.name)) {
                refreshLater.tries = 0;
                refreshLater.restart();
            }
        }
    }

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
                Anim { duration: Theme.anim.normal }
            }
            Behavior on color {
                ColorAnim { duration: Theme.anim.fast }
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
