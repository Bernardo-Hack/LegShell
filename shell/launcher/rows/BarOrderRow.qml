import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher
import qs.launcher.rows

// --- barorder: one section of the bar, its widgets in order (Configurações → Barra) ---
// row: { title, icon, section, optionCursor: true,
//        options: [{ value: widget, label, icon, on }] }   (of the monitor being edited:
//        provider.shownBarScreen)
//   click a widget      on / off on that monitor (⏎)
//   drag it             somewhere else: in this section or another one
// The provider keeps the shared state: heldWidget (picked up with ⇧⏎, moved with
// the arrows), draggedWidget and dropTarget ({ section, index }) while dragging.
PageRow {
    id: order
    body: orderBody

    readonly property string section: row?.section ?? ""
    readonly property var options: row?.options ?? []

    // Where a widget dropped at (x, y) of the well would go: the index of the
    // chip it lands before (the chips wrap to more lines)
    function indexAt(x: real, y: real): int {
        for (let i = 0; i < chipRepeater.count; i++) {
            const c = chipRepeater.itemAt(i);
            if (!c) continue;
            const top = chips.y + c.y;
            if (y < top) return i;
            if (y < top + c.height && x < chips.x + c.x + c.width / 2) return i;
        }
        return options.length;
    }

    ColumnLayout {
        id: orderBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.sm

        RowHeader { row: order.row }

        // The section: its chips, and where a dragged one would land
        Rectangle {
            id: well
            Layout.fillWidth: true
            implicitHeight: Math.max(chips.implicitHeight, Theme.bar.itemHeight) + Theme.spacing.sm * 2
            radius: Theme.radius.md
            color: Qt.alpha(Theme.colors.surfaceVariant, 0.35)
            border.width: dropArea.containsDrag ? 1 : 0
            border.color: Theme.colors.primary

            BarText {
                anchors { left: parent.left; leftMargin: Theme.spacing.md; verticalCenter: parent.verticalCenter }
                visible: order.options.length === 0
                text: I18n.t("vazia: arraste um widget para cá")
                bold: false
                color: Theme.colors.outline
            }

            Flow {
                id: chips
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.sm }
                spacing: Theme.spacing.xs

                Repeater {
                    id: chipRepeater
                    model: order.options

                    Rectangle {
                        id: chip
                        required property var modelData
                        required property int index
                        readonly property bool on: modelData.on
                        readonly property bool held: order.provider?.heldWidget === modelData.value
                        // The option cursor (←/→); ⏎ turns it on / off
                        readonly property bool cursor: order.focused && order.provider.focusOption === index

                        implicitWidth: chipRow.implicitWidth + Theme.spacing.md * 2
                        implicitHeight: Theme.bar.itemHeight
                        radius: Theme.radius.pill(height)
                        // Dragged away: a faint spot where it was
                        opacity: order.provider?.draggedWidget === modelData.value ? 0.3 : on ? 1 : 0.55
                        color: held ? Qt.alpha(Theme.colors.primary, 0.35)
                             : on ? Qt.alpha(Theme.colors.primary, 0.15)
                             : "transparent"
                        border.width: cursor || held ? 2 : 1
                        border.color: cursor || held ? Theme.colors.surfaceText
                                    : on ? Qt.alpha(Theme.colors.primary, 0.6) : Theme.colors.outline

                        RowLayout {
                            id: chipRow
                            anchors.centerIn: parent
                            spacing: Theme.spacing.xs
                            Icon {
                                name: chip.modelData.icon
                                size: 14
                                color: chip.on ? Theme.colors.primary : Theme.colors.surfaceVariantText
                            }
                            BarText {
                                text: chip.modelData.label
                                bold: false
                                color: chip.on ? Theme.colors.surfaceText : Theme.colors.surfaceVariantText
                            }
                        }

                        MouseArea {
                            id: chipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            preventStealing: true   // (the page's Flickable would take the drag)
                            cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                            drag.target: ghost
                            drag.threshold: 6

                            onPressed: mouse => ghost.place(chip, mouse)
                            readonly property bool dragging: drag.active
                            onDraggingChanged: {
                                if (dragging) {
                                    order.provider.heldWidget = "";
                                    order.provider.draggedWidget = chip.modelData.value;
                                    ghost.visible = true;
                                } else {
                                    ghost.finish();
                                }
                            }
                            onClicked: {
                                order.provider.focusAt(order.rowIndex);
                                order.provider.focusOption = chip.index;
                                order.provider.useRow(order.row, false);
                            }
                        }
                    }
                }
            }

            // Where it would land
            Rectangle {
                readonly property int at: order.provider?.dropTarget?.section === order.section ? order.provider.dropTarget.index : -1
                readonly property Item before: at >= 0 ? chipRepeater.itemAt(at) : null
                readonly property Item last: chipRepeater.count > 0 ? chipRepeater.itemAt(chipRepeater.count - 1) : null
                visible: at >= 0
                width: 3
                radius: 1
                height: Theme.bar.itemHeight
                color: Theme.colors.primary
                x: before ? chips.x + before.x - Theme.spacing.xs / 2 - 1
                 : last ? chips.x + last.x + last.width + Theme.spacing.xs / 2 - 1
                 : chips.x
                y: chips.y + ((before ?? last)?.y ?? 0)
            }

            DropArea {
                id: dropArea
                anchors.fill: parent
                keys: ["barwidget"]
                onPositionChanged: drag => order.provider.dropTarget = { section: order.section, index: order.indexAt(drag.x, drag.y) }
                onExited: {
                    if (order.provider.dropTarget?.section === order.section) order.provider.dropTarget = null;
                }
            }
        }
    }

    // What follows the mouse while dragging: a copy of the chip, on top of the
    // whole window (moved there when the drag starts: a row can't draw over the
    // next one)
    Rectangle {
        id: ghost
        property string widget: ""
        visible: false
        z: 1000
        width: ghostRow.implicitWidth + Theme.spacing.md * 2
        height: Theme.bar.itemHeight
        radius: Theme.radius.pill(height)
        color: Theme.colors.primary
        Drag.active: visible
        Drag.keys: ["barwidget"]

        RowLayout {
            id: ghostRow
            anchors.centerIn: parent
            spacing: Theme.spacing.xs
            Icon { id: ghostIcon; size: 14; color: Theme.colors.primaryText }
            BarText { id: ghostText; bold: false; color: Theme.colors.primaryText }
        }

        // On the chip pressed (the drag moves it from there)
        function place(chip, mouse) {
            widget = chip.modelData.value;
            ghostIcon.name = chip.modelData.icon;
            ghostText.text = chip.modelData.label;
            parent = order.Window.contentItem;
            const p = chip.mapToItem(parent, 0, 0);
            x = p.x;
            y = p.y;
            Drag.hotSpot.x = mouse.x;
            Drag.hotSpot.y = mouse.y;
        }
        // Let go: to where it was pointing at (if a section)
        function finish() {
            const target = order.provider.dropTarget;
            const screen = order.provider.shownBarScreen;
            const from = Preferences.barLayoutOf(screen)[order.section].indexOf(widget);
            visible = false;
            parent = order;
            order.provider.draggedWidget = "";
            order.provider.dropTarget = null;
            if (!target) return;
            // Counted with it still in place: past its old spot, one less
            const index = target.section === order.section && target.index > from ? target.index - 1 : target.index;
            const w = widget;
            Qt.callLater(() => Preferences.moveBarWidget(screen, w, target.section, index));
        }
    }
}
