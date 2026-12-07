import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme

Scope {
    Variants {
        model: Quickshell.screens.filter(s => Preferences.barShown(s.name))

        PanelWindow {
            id: window

            required property var modelData
            screen: modelData

            readonly property bool atBottom: Preferences.barPositionOf(modelData.name) === "bottom"

            anchors {
                top: !atBottom
                bottom: atBottom
                left: true
                right: true
            }

            implicitHeight: Theme.bar.height

            color: "transparent"

            BarTooltip { bar: window }

            Rectangle {
                anchors.fill: parent
                color: Theme.colors.panel
                topLeftRadius: window.atBottom ? Theme.bar.radius : 0
                topRightRadius: window.atBottom ? Theme.bar.radius : 0
                bottomLeftRadius: window.atBottom ? 0 : Theme.bar.radius
                bottomRightRadius: window.atBottom ? 0 : Theme.bar.radius
            }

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
