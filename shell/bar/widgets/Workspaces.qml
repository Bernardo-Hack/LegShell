import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.theme
import qs.components
import qs.config
import qs.bar.parts

Capsule {
    id: root

    required property ShellScreen screen

    readonly property int pillSize: 8
    readonly property int activePillWidth: pillSize * 2.5

    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)

    readonly property var workspaces: Hyprland.workspaces.values
        .filter(ws => !isSpecial(ws) && ws.monitor === root.monitor)
        .sort((a, b) => (a.id > 0) !== (b.id > 0) ? (a.id > 0 ? -1 : 1)
            : a.id > 0 ? a.id - b.id : a.name.localeCompare(b.name))

    function isSpecial(ws): bool {
        return ws.name.startsWith("special:") || ws.lastIpcObject?.type === "special";
    }

    function go(ws) {
        const target = ws.id > 0 ? String(ws.id) : "name:" + ws.name;
        Hyprland.dispatch(`hl.dsp.focus({ workspace = "${target.replace(/["\\]/g, "\\$&")}" })`);
    }

    spacing: Theme.spacing.sm

    function step(dir: int) {
        const list = root.workspaces;
        const current = list.findIndex(ws => ws.active);
        const next = list[current + dir];
        if (next)
            root.go(next);
    }

    Repeater {
        model: root.workspaces

        delegate: Rectangle {
            id: pill

            required property HyprlandWorkspace modelData

            readonly property bool isActive: modelData.active
            readonly property bool hasWindows: modelData.toplevels.values.length > 0
            readonly property bool hovered: mouseArea.containsMouse

            readonly property real long: isActive ? root.activePillWidth : root.pillSize
            implicitHeight: root.vertical ? long : root.pillSize
            implicitWidth: root.vertical ? root.pillSize : long
            radius: Theme.radius.pill(root.pillSize)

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
            Behavior on implicitHeight {
                Anim { duration: Theme.anim.normal }
            }
            Behavior on color {
                ColorAnim { duration: Theme.anim.fast }
            }

            MouseArea {
                id: mouseArea
                anchors {
                    fill: parent
                    leftMargin: root.vertical ? -8 : -2
                    rightMargin: root.vertical ? -8 : -2
                    topMargin: root.vertical ? -2 : -8
                    bottomMargin: root.vertical ? -2 : -8
                }
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.go(pill.modelData)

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
