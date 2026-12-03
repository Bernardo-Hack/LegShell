import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme

// The bar: one window per monitor, with 3 sections (start, center, end).
// Each monitor's bar is its own (Configurações → Barra): shown or not
// (Preferences.barShown), at the top or the bottom (barPositionOf), its
// widgets in their order (barLayoutOf: one BarWidget each), each on or off
// (barWidget).
Scope {
    Variants {
        model: Quickshell.screens.filter(s => Preferences.barShown(s.name))

        PanelWindow {
            id: window

            required property var modelData
            screen: modelData

            // (read by the popups that hang from it: BarPopup, the tray's menu)
            readonly property bool atBottom: Preferences.barPositionOf(modelData.name) === "bottom"

            anchors {
                top: !atBottom
                bottom: atBottom
                left: true
                right: true
            }

            implicitHeight: Theme.bar.height

            // The window is transparent; the background is drawn by the Rectangle
            // below, because it can round only the corners away from the screen's edge.
            color: "transparent"

            // The floating hint of this bar's widgets (components/Tooltip.qml)
            BarTooltip { bar: window }

            Rectangle {
                anchors.fill: parent
                color: Theme.colors.panel
                topLeftRadius: window.atBottom ? Theme.bar.radius : 0
                topRightRadius: window.atBottom ? Theme.bar.radius : 0
                bottomLeftRadius: window.atBottom ? 0 : Theme.bar.radius
                bottomRightRadius: window.atBottom ? 0 : Theme.bar.radius
            }

            // The sections, in this monitor's order (barLayoutOf). Small icon
            // widgets side by side share a capsule (groupable)
            readonly property var groupable: ["keepawake", "notifications", "network", "volume"]
            function chunks(section: string): var {
                const out = [];
                for (const w of Preferences.barLayoutOf(modelData.name)[section]) {
                    const last = out[out.length - 1];
                    if (groupable.includes(w) && last?.grouped) last.widgets.push(w);
                    else out.push({ widgets: [w], grouped: groupable.includes(w) });
                }
                return out;
            }

            // Left
            RowLayout {
                anchors {
                    left: parent.left
                    leftMargin: Theme.bar.padding
                    verticalCenter: parent.verticalCenter
                }
                spacing: Theme.spacing.md

                Repeater {
                    model: window.chunks("left")
                    BarChunk {
                        required property var modelData
                        widgets: modelData.widgets
                        grouped: modelData.grouped
                        screen: window.screen
                        visible: wanted
                    }
                }
            }

            // Center
            RowLayout {
                anchors.centerIn: parent
                spacing: Theme.spacing.md

                Repeater {
                    model: window.chunks("center")
                    BarChunk {
                        required property var modelData
                        widgets: modelData.widgets
                        grouped: modelData.grouped
                        screen: window.screen
                        visible: wanted
                    }
                }
            }

            // Right
            RowLayout {
                anchors {
                    right: parent.right
                    rightMargin: Theme.bar.padding
                    verticalCenter: parent.verticalCenter
                }
                spacing: Theme.spacing.md

                Repeater {
                    model: window.chunks("right")
                    BarChunk {
                        required property var modelData
                        widgets: modelData.widgets
                        grouped: modelData.grouped
                        screen: window.screen
                        visible: wanted
                    }
                }
            }
        }
    }
}
