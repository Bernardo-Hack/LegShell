import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services

// Window switcher (Super+Tab): the windows' app icons in a CIRCLE around the
// mouse cursor, with the selected one's full title in the middle (under the
// cursor). Logic in services/Windows.qml.
//   Tab / → next   Shift+Tab / ← previous   move the mouse towards an icon = select it
//   release Super / Enter / click = go to it   Esc / right click = cancel
Scope {
    LazyLoader {
        active: Windows.open

        PanelWindow {
            id: window

            // The monitor the cursor is on
            screen: Quickshell.screens.find(s => Windows.cursor.x >= s.x && Windows.cursor.x < s.x + s.width
                                              && Windows.cursor.y >= s.y && Windows.cursor.y < s.y + s.height)
                    ?? Quickshell.screens[0]

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "qs-switcher"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"

            readonly property int count: Windows.windows.length
            readonly property int itemSize: 72
            readonly property int labelWidth: 120
            readonly property int hubWidth: 240
            // Big enough that the icons (plus their labels) don't touch each other,
            // and that the labels stay clear of the hub in the middle — measured at
            // 30° from the horizontal, the tightest spot when the hub grows to 3 lines
            readonly property real radius: Math.max((hubWidth / 2 + labelWidth / 2 + Theme.spacing.xl) / Math.cos(Math.PI / 6),
                                                    count * (labelWidth + Theme.spacing.sm) / (2 * Math.PI))
            // Room the circle needs around its center (icon + label below it)
            readonly property real reach: radius + itemSize / 2 + 40

            // Center = the cursor, pushed inwards if the circle wouldn't fit on screen
            readonly property real cx: Math.max(reach, Math.min(width - reach, Windows.cursor.x - screen.x))
            readonly property real cy: Math.max(reach, Math.min(height - reach, Windows.cursor.y - screen.y))

            // Position of item i: starting at the top, clockwise
            function angleOf(i: int): real {
                return -Math.PI / 2 + i * 2 * Math.PI / count;
            }

            // Dims the screen so the circle (and its labels) read over any background
            Rectangle {
                anchors.fill: parent
                color: Qt.alpha("black", 0.45)
                opacity: 0
                Component.onCompleted: opacity = 1
                Behavior on opacity { Anim {} }
            }

            // ===== Mouse: the direction from the center picks the window =====
            // (like a pie menu). Inside a small dead zone around the center
            // nothing changes, so a still cursor never moves the selection.
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onPositionChanged: mouse => {
                    const dx = mouse.x - window.cx, dy = mouse.y - window.cy;
                    if (Math.hypot(dx, dy) < 40 || window.count === 0) return;
                    // Angle measured from the top, clockwise → nearest item
                    const a = (Math.atan2(dy, dx) + Math.PI / 2 + 2 * Math.PI) % (2 * Math.PI);
                    Windows.selected = Math.round(a / (2 * Math.PI / window.count)) % window.count;
                }
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton) Windows.cancel();
                    else Windows.confirm();
                }
            }

            // ===== Everything in the circle (fades / grows in like the launcher) =====
            Item {
                id: wheel
                anchors.fill: parent
                opacity: 0
                scale: 0.97
                Component.onCompleted: { opacity = 1; scale = 1; }
                Behavior on opacity { Anim {} }
                Behavior on scale { Anim {} }

                // --- Hub in the middle: the selected window ---
                Rectangle {
                    id: hub
                    readonly property var current: Windows.windows[Windows.selected] ?? null

                    x: window.cx - width / 2
                    y: window.cy - height / 2
                    width: window.hubWidth
                    height: hubText.implicitHeight + Theme.spacing.lg * 2
                    radius: Math.min(Theme.radius.lg * 2, height / 2)
                    color: Theme.colors.panel
                    border.width: 1
                    border.color: Qt.alpha(Theme.colors.outline, 0.5)

                    ColumnLayout {
                        id: hubText
                        anchors.centerIn: parent
                        width: parent.width - Theme.spacing.lg * 2
                        spacing: 2

                        BarText {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: hub.current?.title || hub.current?.appId || ""
                            wrapMode: Text.Wrap
                            maximumLineCount: 3
                            elide: Text.ElideRight
                            font.pixelSize: Theme.font.size.small
                        }
                        BarText {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: hub.current ? `${hub.current.appId} · ${hub.current.workspace}` : ""
                            bold: false
                            elide: Text.ElideRight
                            font.pixelSize: Theme.font.size.small
                            color: Theme.colors.outline
                        }
                    }
                }

                // --- The windows, around it ---
                Repeater {
                    model: Windows.windows

                    Item {
                        id: item

                        required property var modelData
                        required property int index

                        readonly property bool selected: index === Windows.selected
                        readonly property DesktopEntry entry: DesktopEntries.heuristicLookup(modelData.appId)
                        readonly property real angle: window.angleOf(index)

                        // The icon's center sits on its point of the circle
                        x: window.cx + Math.cos(angle) * window.radius - width / 2
                        y: window.cy + Math.sin(angle) * window.radius - window.itemSize / 2
                        width: window.labelWidth
                        height: window.itemSize + label.implicitHeight + Theme.spacing.xs

                        Rectangle {
                            id: bubble
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: window.itemSize
                            height: window.itemSize
                            radius: Theme.radius.pill(height)
                            color: item.selected ? Qt.alpha(Theme.colors.primary, 0.25) : Theme.colors.panel
                            border.width: item.selected ? 2 : 1
                            border.color: item.selected ? Theme.colors.primary : Qt.alpha(Theme.colors.outline, 0.5)
                            scale: item.selected ? 1.15 : 1
                            Behavior on scale { Anim {} }
                            Behavior on color { ColorAnim {} }

                            IconImage {
                                anchors.centerIn: parent
                                implicitSize: 44
                                source: Quickshell.iconPath(item.entry?.icon ?? item.modelData.appId, true)
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Windows.selected = item.index;
                                    Windows.confirm();
                                }
                            }
                        }

                        // Title on a pill, so it reads over any background. (Mostly
                        // opaque on purpose: it's there for legibility, whatever
                        // the transparency setting is.)
                        Rectangle {
                            id: label
                            anchors.top: bubble.bottom
                            anchors.topMargin: Theme.spacing.sm + (item.selected ? 6 : 0)
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Math.min(parent.width, labelText.implicitWidth + Theme.spacing.md * 2)
                            height: labelText.implicitHeight + Theme.spacing.xs * 2
                            radius: Theme.radius.pill(height)
                            color: item.selected ? Qt.alpha(Theme.colors.primary, 0.9) : Qt.alpha(Theme.colors.surface, 0.9)
                            border.width: item.selected ? 0 : 1
                            border.color: Qt.alpha(Theme.colors.outline, 0.4)
                            Behavior on color { ColorAnim {} }

                            BarText {
                                id: labelText
                                anchors.centerIn: parent
                                width: Math.min(implicitWidth, parent.parent.width - Theme.spacing.md * 2)
                                horizontalAlignment: Text.AlignHCenter
                                text: item.modelData.title || item.modelData.appId
                                elide: Text.ElideRight
                                bold: item.selected
                                font.pixelSize: Theme.font.size.small
                                color: item.selected ? Theme.colors.primaryText : Theme.colors.surfaceText
                            }
                        }
                    }
                }
            }

            // ===== Keyboard =====
            // Super+Tab itself is a Hyprland bind (it calls next()); here: the other
            // keys and, above all, releasing Super = "go to that window".
            Item {
                anchors.fill: parent
                focus: true
                Keys.onPressed: event => {
                    const shift = event.modifiers & Qt.ShiftModifier;
                    if (event.key === Qt.Key_Escape) Windows.cancel();
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) Windows.confirm();
                    else if (event.key === Qt.Key_Backtab || (event.key === Qt.Key_Tab && shift) || event.key === Qt.Key_Left) Windows.previous();
                    else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Right) Windows.next();
                    else return;
                    event.accepted = true;
                }
                Keys.onReleased: event => {
                    if (event.key === Qt.Key_Super_L || event.key === Qt.Key_Super_R || event.key === Qt.Key_Meta) {
                        Windows.confirm();
                        event.accepted = true;
                    }
                }
            }
        }
    }
}
