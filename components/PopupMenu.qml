import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.theme

// A menu in the shell's style (panel color, corners, font). Shows either:
//   - a menu that comes from an app (a QsMenuHandle: the tray icons' menus, over
//     D-Bus) — instead of Qt's plain native menu;
//   - or a plain list of options of our own (a "select", e.g. in the launcher).
//
//   PopupMenu { id: popup; onChosen: entry => ... }
//   ...
//   popup.toggle(item.menu, someItem)   // opens under someItem (or closes it)
//   popup.toggle([{ text: "5 min", value: 5, checked: true }, ...], someItem)
//
// A plain option: { text, value?, iconName? (Lucide), enabled? (default true),
// isSeparator?, buttonType? (QsMenuButtonType), checked?, swatch? (colors for a
// ColorSwatch: { surface, primary, secondary, tertiary }; null = "…") }. Choosing it emits
// chosen(entry); an app's entry is triggered (the app reacts) and chosen too.
//
// What an entry can have: icon, check box / radio, separator, disabled, submenu.
// Submenus open IN PLACE, with a "‹ back" row on top (no menus spilling sideways).
// One cursor, like the launcher: the mouse or ↑/↓ move it, ⏎ uses the entry,
// → / ← go into a submenu / back, esc (or a click outside) closes.
PopupWindow {
    id: root

    // What's shown: an app's menu (QsMenuHandle: SystemTrayItem.menu) OR a plain
    // list (items). And what it hangs under.
    property QsMenuHandle menu: null
    property var items: null
    property Item anchorItem: null

    signal chosen(var entry)

    // Open submenus, innermost last (QsMenuEntry objects). Empty = the menu itself.
    property var stack: []

    // The cursor (index in the entries), -1 = none
    property int cursor: -1

    // Just closed by a click outside? (that same click may land on the icon that
    // opened it: it shouldn't reopen it right away)
    property real closedAt: 0

    // source = a QsMenuHandle or a list of plain options
    function open(source, item) {
        const plain = Array.isArray(source);
        menu = plain ? null : source;
        items = plain ? source : null;
        anchorItem = item;
        stack = [];
        // A plain list starts on its checked option (the current value)
        cursor = plain ? source.findIndex(e => e.checked) : -1;
        visible = true;
    }
    function close() {
        stack = [];
        visible = false;
        closedAt = Date.now();
    }
    // Same anchor = the same button clicked again
    function toggle(source, item) {
        if (visible && anchorItem === item) close();
        else if (!(Date.now() - closedAt < 250 && anchorItem === item)) open(source, item);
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
        if (!entry || entry.isSeparator || entry.enabled === false) return;
        if (entry.hasChildren) return enter(entry);
        if (typeof entry.triggered === "function") entry.triggered();
        chosen(entry);
        close();
    }

    // D-Bus menus mark the access key with "_" (and a real "_" is written "__")
    function label(text: string): string {
        return (text ?? "").replace(/__/g, "\u0000").replace(/_/g, "").replace(/\u0000/g, "_");
    }

    // Keys: esc closes, ↑/↓ (Tab) move, ← back, → into a submenu, ⏎ use.
    // Returns true if the key was for the menu. Called by the menu's own window
    // when it has the keyboard, and by whoever has it otherwise (the launcher).
    function handleKey(event): bool {
        const list = entries;
        if (event.key === Qt.Key_Escape) close();
        else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) moveCursor(1);
        else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) moveCursor(-1);
        else if (event.key === Qt.Key_Left) back();
        else if (event.key === Qt.Key_Right) { if (list[cursor]?.hasChildren) enter(list[cursor]); }
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) use(list[cursor]);
        else return false;
        return true;
    }

    // ↑/↓: next usable entry (skips separators and disabled ones)
    function moveCursor(step: int) {
        const list = entries;
        const n = list.length;
        let i = cursor;
        for (let tries = 0; tries < n; tries++) {
            i = (i + step + n) % n;
            if (!list[i].isSeparator && list[i].enabled !== false) {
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
    // The entries shown now (a JS list either way)
    readonly property var entries: items ?? [opener0, opener1, opener2, opener3][stack.length].children.values

    // true = opens ABOVE the item (e.g. the tray when the bar is at the bottom).
    // Assumes the item's window sits on the screen's bottom edge.
    property bool upward: false

    anchor.item: anchorItem
    // A few px below (or above) the item
    anchor.rect: Qt.rect(0, upward ? -Theme.spacing.sm : 0, anchorItem?.width ?? 0, (anchorItem?.height ?? 0) + Theme.spacing.sm)
    anchor.edges: upward ? Edges.Top : Edges.Bottom
    anchor.gravity: upward ? Edges.Top : Edges.Bottom

    // Tallest the list of entries may get: from where the menu starts to the
    // screen's far edge (minus a margin and the card's own extras)
    readonly property real maxListHeight: {
        const screenHeight = screen?.height ?? 1080;
        let room;
        if (upward) {
            // From the item's top up to the screen's top
            const below = anchorItem ? (anchorItem.Window.window?.height ?? 0) - anchorItem.mapToItem(null, 0, 0).y : 0;
            room = screenHeight - below;
        } else {
            room = screenHeight - (anchorItem ? anchorItem.mapToItem(null, 0, anchorItem.height).y : 0);
        }
        return Math.max(120, room - Theme.spacing.sm - Theme.spacing.lg * 2 - 60);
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
        if (visible) {
            opening.restart();
            Qt.callLater(() => grab.active = root.visible);
        }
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

        // Opens like the panels (a bit faster: it's a menu), growing from the
        // side next to its item
        transformOrigin: root.upward ? Item.Bottom : Item.Top
        PanelEnter { id: opening; target: card; duration: Theme.anim.fast }

        // Keys (the focus grab gives this window the keyboard)
        Item {
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => event.accepted = root.handleKey(event)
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

                            required property var modelData   // QsMenuEntry or a plain option
                            readonly property bool isSeparator: modelData.isSeparator === true
                            required property int index

                            Layout.fillWidth: true
                            implicitWidth: entryItem.isSeparator ? 0 : row.implicitWidth
                            implicitHeight: entryItem.isSeparator ? Theme.spacing.sm + 1 : row.implicitHeight

                            // --- Separator ---
                            Rectangle {
                                visible: entryItem.isSeparator
                                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.spacing.sm }
                                height: 1
                                color: Qt.alpha(Theme.colors.outline, 0.3)
                            }

                            // --- Entry ---
                            MenuRow {
                                id: row
                                visible: !entryItem.isSeparator
                                anchors { left: parent.left; right: parent.right }
                                entry: entryItem.modelData
                                icon: entryItem.modelData.iconName ?? ""
                                // App menus mark access keys with "_"; our own texts are plain
                                text: root.items ? entryItem.modelData.text : root.label(entryItem.modelData.text)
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
                readonly property bool checked: menuRow.entry?.checkState === Qt.Checked || menuRow.entry?.checked === true
                name: menuRow.entry?.buttonType === QsMenuButtonType.RadioButton
                    ? (checked ? "circle-dot" : "circle")
                    : (checked ? "square-check" : "square")
                size: 14
                color: checked ? Theme.colors.primary : Theme.colors.surfaceVariantText
            }

            // The app's own icon, or a Lucide one
            IconImage {
                visible: (menuRow.entry?.icon ?? "") !== "" && !root.items
                source: root.items ? "" : (menuRow.entry?.icon ?? "")
                implicitSize: 16
            }
            Icon {
                visible: menuRow.icon !== ""
                name: menuRow.icon
                size: 14
                color: Theme.colors.primary
            }

            // A plain option's colors (the matugen styles)
            ColorSwatch {
                visible: menuRow.entry?.swatch !== undefined
                small: true
                colors: menuRow.entry?.swatch ?? null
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
