import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.theme

// A menu in the shell's style (panel color, corners, font), for menus that come
// from apps — the tray icons' menus (over D-Bus) — instead of Qt's plain native menu.
//
//   PopupMenu { id: popup }
//   ...
//   popup.toggle(item.menu, someItem)   // opens under someItem (or closes it)
//
// What an entry can have: icon, check box / radio, separator, disabled, submenu.
// Submenus open IN PLACE, with a "‹ back" row on top (no menus spilling sideways).
// One cursor, like the launcher: the mouse or ↑/↓ move it, ⏎ uses the entry,
// → / ← go into a submenu / back, esc (or a click outside) closes.
PopupWindow {
    id: root

    // The menu shown (a QsMenuHandle: SystemTrayItem.menu) and what it hangs under
    property QsMenuHandle menu: null
    property Item anchorItem: null

    // Open submenus, innermost last (QsMenuEntry objects). Empty = the menu itself.
    property var stack: []

    // The cursor (index in the entries), -1 = none
    property int cursor: -1

    // Just closed by a click outside? (that same click may land on the icon that
    // opened it: it shouldn't reopen it right away)
    property real closedAt: 0

    function open(handle, item) {
        menu = handle;
        anchorItem = item;
        stack = [];
        cursor = -1;
        visible = true;
    }
    function close() {
        stack = [];
        visible = false;
        closedAt = Date.now();
    }
    function toggle(handle, item) {
        if (visible && menu === handle) close();
        else if (!(Date.now() - closedAt < 250 && menu === handle)) open(handle, item);
    }

    function enter(entry) {
        if (stack.length >= maxDepth) return;
        stack = stack.concat([entry]);
        cursor = -1;
    }
    function back() {
        if (stack.length === 0) return;
        stack = stack.slice(0, -1);
        cursor = -1;
    }
    // Click / ⏎ on an entry
    function use(entry) {
        if (!entry || entry.isSeparator || !entry.enabled) return;
        if (entry.hasChildren) return enter(entry);
        entry.triggered();
        close();
    }

    // D-Bus menus mark the access key with "_" (and a real "_" is written "__")
    function label(text: string): string {
        return (text ?? "").replace(/__/g, "\u0000").replace(/_/g, "").replace(/\u0000/g, "_");
    }

    // ↑/↓: next usable entry (skips separators and disabled ones)
    function moveCursor(step: int) {
        const list = entries.values;
        const n = list.length;
        let i = cursor;
        for (let tries = 0; tries < n; tries++) {
            i = (i + step + n) % n;
            if (!list[i].isSeparator && list[i].enabled) {
                cursor = i;
                return;
            }
        }
    }

    // One opener PER LEVEL, all kept open: when a menu's opener lets go of it, the
    // app drops its entries — submenus included (the submenu we just went into
    // would come back empty). So the parents stay open while we're inside.
    // (3 levels of submenus is plenty for tray menus.)
    readonly property int maxDepth: 3
    QsMenuOpener { id: opener0; menu: root.visible ? root.menu : null }
    QsMenuOpener { id: opener1; menu: root.stack[0] ?? null }
    QsMenuOpener { id: opener2; menu: root.stack[1] ?? null }
    QsMenuOpener { id: opener3; menu: root.stack[2] ?? null }
    readonly property var entries: [opener0, opener1, opener2, opener3][stack.length].children

    anchor.item: anchorItem
    // A few px below the item
    anchor.rect: Qt.rect(0, 0, anchorItem?.width ?? 0, (anchorItem?.height ?? 0) + Theme.spacing.sm)
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom

    // Tallest the list of entries may get: from where the menu starts down to
    // the bottom of the screen (minus a margin and the card's own extras)
    readonly property real maxListHeight: {
        const screenHeight = screen?.height ?? 1080;
        const top = anchorItem ? anchorItem.mapToItem(null, 0, anchorItem.height).y : 0;
        return Math.max(120, screenHeight - top - Theme.spacing.sm - Theme.spacing.lg * 2 - 60);
    }

    visible: false
    color: "transparent"
    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    // A click anywhere outside the menu closes it. The grab only takes if the
    // popup's surface already exists: turned on in the same step as "visible",
    // Hyprland gets it with no window and it never activates. So: one turn later.
    HyprlandFocusGrab {
        id: grab
        windows: [root]
        onCleared: if (root.visible) root.close()
    }
    onVisibleChanged: {
        if (visible) Qt.callLater(() => grab.active = root.visible);
        else grab.active = false;
    }

    Rectangle {
        id: card

        readonly property int padding: Theme.spacing.xs

        implicitWidth: Math.round(Math.min(360, Math.max(200, column.implicitWidth + padding * 2)))
        implicitHeight: column.implicitHeight + padding * 2
        radius: Theme.radius.lg
        color: Theme.colors.panel
        border.width: 1
        border.color: Qt.alpha(Theme.colors.outline, 0.5)

        // Same entrance as the panels: fade + grow a little
        opacity: root.visible ? 1 : 0
        scale: root.visible ? 1 : 0.97
        transformOrigin: Item.Top
        Behavior on opacity { Anim { duration: Theme.anim.fast } }
        Behavior on scale { Anim { duration: Theme.anim.fast } }

        // Keys (the focus grab gives this window the keyboard)
        Item {
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                const list = root.entries.values;
                if (event.key === Qt.Key_Escape) root.close();
                else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) root.moveCursor(1);
                else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) root.moveCursor(-1);
                else if (event.key === Qt.Key_Left) root.back();
                else if (event.key === Qt.Key_Right && list[root.cursor]?.hasChildren) root.enter(list[root.cursor]);
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.use(list[root.cursor]);
                else return;
                event.accepted = true;
            }
        }

        ColumnLayout {
            id: column
            anchors { fill: parent; margins: card.padding }
            spacing: 0

            // "‹ Parent" — only inside a submenu
            MenuRow {
                visible: root.stack.length > 0
                highlighted: hovered
                icon: "chevron-left"
                text: root.label(root.stack[root.stack.length - 1]?.text ?? "")
                bold: true
                onClicked: root.back()
            }
            Rectangle {
                visible: root.stack.length > 0
                Layout.fillWidth: true
                Layout.margins: Theme.spacing.xs
                implicitHeight: 1
                color: Qt.alpha(Theme.colors.outline, 0.3)
            }

            // The entries: scroll when they don't fit on the screen (e.g. a list
            // of 72 packages). The card grows up to maxListHeight, then scrolls.
            Flickable {
                id: flick

                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(list.implicitHeight, root.maxListHeight)
                implicitWidth: list.implicitWidth
                contentHeight: list.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height

                ColumnLayout {
                    id: list
                    width: flick.width
                    spacing: 0

                    Repeater {
                        id: repeater
                        model: root.entries

                        delegate: Item {
                            id: entryItem

                            required property QsMenuEntry modelData
                            required property int index

                            Layout.fillWidth: true
                            implicitWidth: modelData.isSeparator ? 0 : row.implicitWidth
                            implicitHeight: modelData.isSeparator ? Theme.spacing.sm + 1 : row.implicitHeight

                            // --- Separator ---
                            Rectangle {
                                visible: entryItem.modelData.isSeparator
                                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.spacing.sm }
                                height: 1
                                color: Qt.alpha(Theme.colors.outline, 0.3)
                            }

                            // --- Entry ---
                            MenuRow {
                                id: row
                                visible: !entryItem.modelData.isSeparator
                                anchors { left: parent.left; right: parent.right }
                                entry: entryItem.modelData
                                text: root.label(entryItem.modelData.text)
                                highlighted: root.cursor === entryItem.index
                                onHoveredChanged: if (hovered && enabled) root.cursor = entryItem.index
                                onClicked: root.use(entryItem.modelData)
                            }
                        }
                    }
                }

                // A thin bar on the right showing where we are (only when it scrolls)
                Rectangle {
                    visible: flick.interactive
                    parent: flick
                    anchors.right: parent.right
                    width: 3
                    radius: 1.5
                    y: flick.visibleArea.yPosition * flick.height
                    height: flick.visibleArea.heightRatio * flick.height
                    color: Qt.alpha(Theme.colors.surfaceVariantText, 0.5)
                }

                // ↑/↓ past the edge: scroll so the cursor's entry stays in view
                Connections {
                    target: root
                    function onCursorChanged() {
                        const item = repeater.itemAt(root.cursor);
                        if (!item) return;
                        if (item.y < flick.contentY) flick.contentY = item.y;
                        else if (item.y + item.height > flick.contentY + flick.height)
                            flick.contentY = item.y + item.height - flick.height;
                    }
                    // Another (sub)menu: start at its top
                    function onStackChanged() { flick.contentY = 0; }
                    function onMenuChanged() { flick.contentY = 0; }
                }
            }
        }
    }

    // One clickable row: [check/radio] [icon] text [›]
    component MenuRow: Rectangle {
        id: menuRow

        property var entry: null          // QsMenuEntry (null = a plain row, e.g. "back")
        property string icon: ""          // Lucide icon, for plain rows
        property string text: ""
        property bool bold: false
        property bool highlighted: false
        readonly property bool hovered: rowMouse.containsMouse

        signal clicked

        enabled: entry?.enabled ?? true
        Layout.fillWidth: true
        implicitWidth: content.implicitWidth + Theme.spacing.md * 2
        implicitHeight: Theme.font.size.normal + 18
        radius: Theme.radius.md
        color: highlighted && enabled ? Theme.colors.surfaceVariant : Qt.alpha(Theme.colors.surfaceVariant, 0)
        Behavior on color { ColorAnim { duration: Theme.anim.fast } }
        opacity: enabled ? 1 : 0.45

        RowLayout {
            id: content
            anchors { fill: parent; leftMargin: Theme.spacing.md; rightMargin: Theme.spacing.md }
            spacing: Theme.spacing.sm

            // Check box / radio button
            Icon {
                visible: (menuRow.entry?.buttonType ?? QsMenuButtonType.None) !== QsMenuButtonType.None
                readonly property bool checked: menuRow.entry?.checkState === Qt.Checked
                name: menuRow.entry?.buttonType === QsMenuButtonType.RadioButton
                    ? (checked ? "circle-dot" : "circle")
                    : (checked ? "square-check" : "square")
                size: 14
                color: checked ? Theme.colors.primary : Theme.colors.surfaceVariantText
            }

            // The app's own icon, or a Lucide one
            IconImage {
                visible: (menuRow.entry?.icon ?? "") !== ""
                source: menuRow.entry?.icon ?? ""
                implicitSize: 16
            }
            Icon {
                visible: menuRow.icon !== ""
                name: menuRow.icon
                size: 14
                color: Theme.colors.primary
            }

            BarText {
                Layout.fillWidth: true
                text: menuRow.text
                textFormat: Text.PlainText
                bold: menuRow.bold
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Icon {
                visible: menuRow.entry?.hasChildren ?? false
                name: "chevron-right"
                size: 14
                color: Theme.colors.surfaceVariantText
            }
        }

        MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: menuRow.enabled
            cursorShape: Qt.PointingHandCursor
            onClicked: menuRow.clicked()
        }
    }
}
