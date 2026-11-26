import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services
import qs.config

// Session menu: dimmed screen + central panel with the actions.
//   1-5 = choose   ←/→ = navigate   Enter = confirm   Esc = cancel/close
//   Actions with a countdown: pressing again (or Esc) cancels.
Scope {
    id: root

    // Lets it be opened/closed from outside:  qs ipc call session toggle
    // (that's how a Hyprland keybind opens the menu)
    IpcHandler {
        target: "session"

        function toggle(): void { Session.toggleMenu(); }
        function open(): void { Session.openMenu(); }
        function close(): void { Session.closeMenu(); }
    }

    // LazyLoader: the window only EXISTS while the menu is open.
    // Closed = destroyed (uses no memory, and the state resets by itself).
    LazyLoader {
        active: Session.menuOpen

        PanelWindow {
            id: window

            // Opens on the focused monitor.
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

            // Full screen, on top of everything (including the bars).
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "qs-session"
            // Exclusive = the whole keyboard comes here while it's open.
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            color: "transparent"

            // ===== State =====
            property int selected: 0
            // Action counting down, by its POSITION in the list (-1 = none).
            // We can't store the object and compare with "===": the Repeater hands out
            // a COPY of each item as modelData, so it would never be "the same".
            property int pendingIndex: -1
            property int remaining: 0     // whole seconds, for the "Em 3…" text
            property real progress: 1     // 1 → 0, continuous, for the bar

            function choose(index: int) {
                const action = Session.actions[index];
                selected = index;
                if (pendingIndex === index) {
                    cancel(); // same action again = give up
                } else if (action.countdown > 0) {
                    pendingIndex = index;
                    remaining = action.countdown;
                    countdown.restart();
                    progressAnim.duration = action.countdown * 1000;
                    progressAnim.restart();
                } else {
                    Session.run(action);
                }
            }

            function cancel() {
                countdown.stop();
                progressAnim.stop();
                pendingIndex = -1;
            }

            // Text: ticks once per second and runs the action at the end.
            Timer {
                id: countdown
                interval: 1000
                repeat: true
                onTriggered: {
                    window.remaining--;
                    if (window.remaining <= 0) {
                        stop();
                        Session.run(Session.actions[window.pendingIndex]);
                    }
                }
            }

            // Bar: animates "progress" smoothly from 1 to 0 over the whole countdown.
            NumberAnimation {
                id: progressAnim
                target: window
                property: "progress"
                from: 1
                to: 0
            }

            // Dimmed Background
            Rectangle {
                id: backdrop
                anchors.fill: parent
                color: Qt.alpha("black", 0.45)
                opacity: 0
                NumberAnimation on opacity { to: 1; duration: Theme.anim.normal }

                MouseArea {
                    anchors.fill: parent
                    onClicked: Session.closeMenu()
                }
            }

            // Keyboard inputs
            Item {
                anchors.fill: parent
                focus: true

                Keys.onPressed: event => {
                    const n = Session.actions.length;
                    if (event.key === Qt.Key_Escape) {
                        if (window.pendingIndex >= 0) window.cancel();
                        else Session.closeMenu();
                    } else if (event.key === Qt.Key_Left || event.key === Qt.Key_H) {
                        window.selected = (window.selected - 1 + n) % n;
                    } else if (event.key === Qt.Key_Right || event.key === Qt.Key_L || event.key === Qt.Key_Tab) {
                        window.selected = (window.selected + 1) % n;
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                        window.choose(window.selected);
                    } else if (event.key >= Qt.Key_1 && event.key < Qt.Key_1 + n) {
                        window.choose(event.key - Qt.Key_1);
                    } else {
                        return;
                    }
                    event.accepted = true;
                }
            }

            // Panel
            Rectangle {
                id: panel
                anchors.centerIn: parent

                implicitWidth: buttons.implicitWidth + Theme.spacing.xl * 2
                implicitHeight: buttons.implicitHeight + Theme.spacing.xl * 2
                radius: Theme.radius.lg
                color: Theme.colors.surface
                border.width: 1
                border.color: Qt.alpha(Theme.colors.outline, 0.5)

                // Enter: appears growing a tiny bit
                opacity: 0
                scale: 0.90
                ParallelAnimation {
                    running: true
                    NumberAnimation { target: panel; property: "opacity"; to: 1; duration: Theme.anim.normal }
                    NumberAnimation { target: panel; property: "scale"; to: 1; duration: Theme.anim.normal; easing.type: Easing.OutCubic }
                }

                // A click INSIDE the panel must not close the menu (the backdrop is underneath).
                MouseArea { anchors.fill: parent }

                // Selection highlight: ONE single rectangle that slides to the selected
                // button. Declared before the buttons = drawn underneath them.
                Rectangle {
                    id: highlight

                    // The selected button. "count" in the binding makes it recalculate when
                    // the Repeater finishes creating the buttons.
                    readonly property Item target: repeater.count > 0 ? repeater.itemAt(window.selected) : null
                    readonly property bool destructive: Session.actions[window.selected]?.destructive ?? false

                    visible: target !== null
                    x: buttons.x + (target?.x ?? 0)
                    y: buttons.y + (target?.y ?? 0)
                    width: target?.width ?? 0
                    height: target?.height ?? 0

                    radius: Theme.radius.md
                    color: Theme.colors.surfaceVariant
                    border.width: 1
                    border.color: Qt.alpha(destructive ? Theme.colors.error : Theme.colors.primary, 0.6)

                    // Only animates after the panel's entrance: otherwise, on open, the highlight
                    // would slide all the way from the left (x = 0) to the first button.
                    Behavior on x {
                        enabled: panel.opacity >= 1
                        NumberAnimation { duration: Theme.anim.normal; easing.type: Easing.OutCubic }
                    }
                    Behavior on border.color { ColorAnimation { duration: Theme.anim.normal } }
                }

                RowLayout {
                    id: buttons
                    anchors.centerIn: parent
                    spacing: Theme.spacing.md

                    Repeater {
                        id: repeater
                        model: Session.actions

                        delegate: ActionButton {}
                    }
                }
            }

            // Action Button
            component ActionButton: Rectangle {
                id: button

                required property var modelData
                required property int index

                readonly property bool isPending: window.pendingIndex === index
                readonly property color accent: modelData.destructive ? Theme.colors.error : Theme.colors.primary

                implicitWidth: 104
                implicitHeight: 104
                radius: Theme.radius.md
                // The selection is drawn by the "highlight" above; here only the countdown tint.
                color: isPending ? Qt.alpha(accent, 0.18) : Qt.alpha(accent, 0)
                Behavior on color { ColorAnimation { duration: Theme.anim.normal } }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Theme.spacing.md

                    Icon {
                        Layout.alignment: Qt.AlignHCenter
                        name: button.isPending ? "timer" : button.modelData.icon
                        size: 32
                        color: button.accent
                    }

                    BarText {
                        Layout.alignment: Qt.AlignHCenter
                        text: button.isPending ? I18n.t("Em %1…", window.remaining) : I18n.t(button.modelData.label)
                        color: button.isPending ? button.accent : Theme.colors.surfaceText
                    }
                }

                // Shortcut number in the corner
                BarText {
                    anchors { top: parent.top; right: parent.right; margins: Theme.spacing.sm }
                    text: button.index + 1
                    bold: false
                    font.pixelSize: Theme.font.size.small
                    color: Theme.colors.outline
                }

                // Countdown progress bar (shrinks until it disappears)
                Rectangle {
                    visible: button.isPending
                    anchors { bottom: parent.bottom; left: parent.left; margins: Theme.spacing.sm }
                    height: 3
                    radius: 2
                    color: button.accent
                    width: (parent.width - Theme.spacing.sm * 2) * window.progress
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: window.selected = button.index
                    onClicked: window.choose(button.index)
                }
            }
        }
    }
}
