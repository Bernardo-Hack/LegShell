import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.theme
import qs.components
import qs.config
import qs.bar.parts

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
    // Numbered workspaces first (by number), then the named ones (by name).
    readonly property var workspaces: Hyprland.workspaces.values
        .filter(ws => !isSpecial(ws) && ws.monitor === root.monitor)
        .sort((a, b) => (a.id > 0) !== (b.id > 0) ? (a.id > 0 ? -1 : 1)
            : a.id > 0 ? a.id - b.id : a.name.localeCompare(b.name))

    // Hyprland 0.57 sends no "id" for named ("name:gaming") and special
    // workspaces, and Quickshell then gives BOTH id -1 — so "id > 0" would
    // also hide the named ones. Specials are told apart by name.
    function isSpecial(ws): bool {
        return ws.name.startsWith("special:") || ws.lastIpcObject?.type === "special";
    }

    // Go to a workspace. Not ws.activate(): it sends "workspace 2", which the
    // Lua config rejects (and it would use id -1 for a named one).
    function go(ws) {
        const target = ws.id > 0 ? String(ws.id) : "name:" + ws.name;
        Hyprland.dispatch(`hl.dsp.focus({ workspace = "${target.replace(/["\\]/g, "\\$&")}" })`);
    }

    spacing: Theme.spacing.sm

    // Go to the neighboring workspace in the list (dir = +1 or -1).
    function step(dir: int) {
        const list = root.workspaces;
        const current = list.findIndex(ws => ws.active);
        const next = list[current + dir];
        if (next)
            root.go(next);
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
                onClicked: root.go(pill.modelData)

                // Floating hint: which one, and how many windows
                BarTip {
                    anchor: pill
                    text: {
                        const ws = pill.modelData;
                        const n = ws.toplevels.values.length;
                        return [ws.id > 0 ? I18n.t("Área de trabalho %1", ws.id) : ws.name,
                                n === 0 ? I18n.t("vazia") : n === 1 ? I18n.t("1 janela") : I18n.t("%1 janelas", n)].join(" · ");
                    }
                }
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
