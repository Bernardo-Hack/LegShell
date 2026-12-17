import Quickshell
import QtQuick
import qs.config
import qs.theme
import qs.components
import qs.services

Scope {
    Variants {
        model: Quickshell.screens.filter(s => Preferences.barShown(s.name))

        PanelWindow {
            id: window

            required property var modelData
            screen: modelData

            readonly property bool merged: Preferences.barStyleOf(modelData.name) === "merged"
            readonly property string edge: Preferences.barPositionOf(modelData.name)
            readonly property bool vertical: edge === "left" || edge === "right"
            readonly property bool atBottom: edge === "bottom"
            readonly property string popupSide: edge === "left" ? "right" : edge === "right" ? "left" : ""
            readonly property int thickness: Theme.bar.heightOf(modelData.name)
            readonly property int inner: thickness - Theme.bar.border

            anchors {
                top: edge !== "bottom"
                bottom: edge !== "top"
                left: edge !== "right"
                right: edge !== "left"
            }

            implicitHeight: thickness
            implicitWidth: thickness

            color: "transparent"

            WindowTip {
                host: window
                side: window.popupSide || (window.atBottom ? "top" : "bottom")
            }

            Surface {
                shadow: false
                readonly property int hide: -border.width
                anchors.fill: parent
                anchors.topMargin: window.edge === "bottom" ? 0 : hide
                anchors.bottomMargin: window.edge === "top" ? 0 : hide
                anchors.leftMargin: window.edge === "right" ? 0 : hide
                anchors.rightMargin: window.edge === "left" ? 0 : hide
                topLeftRadius: window.edge === "bottom" || window.edge === "right" ? Theme.radius.lg : 0
                topRightRadius: window.edge === "bottom" || window.edge === "left" ? Theme.radius.lg : 0
                bottomLeftRadius: window.edge === "top" || window.edge === "right" ? Theme.radius.lg : 0
                bottomRightRadius: window.edge === "top" || window.edge === "left" ? Theme.radius.lg : 0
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

            Loader {
                anchors.fill: parent
                anchors.topMargin: window.edge === "bottom" ? Theme.bar.border : 0
                anchors.bottomMargin: window.edge === "top" ? Theme.bar.border : 0
                anchors.leftMargin: window.edge === "right" ? Theme.bar.border : 0
                anchors.rightMargin: window.edge === "left" ? Theme.bar.border : 0
                sourceComponent: window.merged ? mergedLayout : classicLayout
            }

            Component {
                id: classicLayout

                Item {
                    BarSection {
                        bar: window
                        name: "left"
                        anchors {
                            left: parent.left
                            leftMargin: Theme.bar.padding
                            verticalCenter: parent.verticalCenter
                        }
                    }
                    BarSection {
                        bar: window
                        name: "center"
                        anchors.centerIn: parent
                    }
                    BarSection {
                        bar: window
                        name: "right"
                        anchors {
                            right: parent.right
                            rightMargin: Theme.bar.padding
                            verticalCenter: parent.verticalCenter
                        }
                    }
                }
            }

            Component {
                id: mergedLayout

                Item {
                    id: body

                    BarSection {
                        id: start
                        bar: window
                        name: "left"
                        x: window.vertical ? Math.round((body.width - width) / 2) : Theme.bar.padding
                        y: window.vertical ? Theme.bar.padding : Math.round((body.height - height) / 2)
                    }
                    BarSection {
                        id: end
                        bar: window
                        name: "right"
                        x: window.vertical ? Math.round((body.width - width) / 2) : body.width - width - Theme.bar.padding
                        y: window.vertical ? body.height - height - Theme.bar.padding : Math.round((body.height - height) / 2)
                    }

                    DockApps {
                        id: apps

                        readonly property real from: (window.vertical ? start.y + start.height : start.x + start.width) + Theme.spacing.lg
                        readonly property real to: (window.vertical ? end.y : end.x) - Theme.spacing.lg
                        readonly property real room: Math.max(0, to - from)
                        readonly property real middle: (window.vertical ? body.height : body.width) / 2
                        readonly property int count: Math.max(1, Dock.apps.length)
                        readonly property real at: Math.max(from, Math.min(to - length, middle - length / 2))

                        side: window.edge
                        cell: Math.max(20, Math.min(window.inner, Math.floor((room - (hasSeparator ? separatorSize : 0)) / count)))
                        iconSize: Math.min(Theme.bar.appIconSize, cell - 12)
                        x: window.vertical ? Math.round((body.width - width) / 2) : Math.round(at)
                        y: window.vertical ? Math.round(at) : Math.round((body.height - height) / 2)
                        clip: length > room
                    }
                }
            }
        }
    }
}
