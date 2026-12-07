import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services
import qs.config

// Spotlight-style launcher.
//   typing = searches every section     tab keys (binds.lua): Super+Space All, Super+D Apps, Super+V Clipboard...
//   Shift+←/→ = switch section   ↑/↓ = move the cursor   Enter = action   Shift+Enter = alternate action
//   Delete = delete the item   Shift+Delete twice = delete everything in the section
//   ONE cursor (Launcher.inPage): in sections with pages (Hardware, Configurações)
//   → / Enter take it into the page, where ↑/↓ pick a control and ←/→ adjust it;
//   ← (on a control that doesn't adjust) / Esc bring it back to the list.
//   Esc = back to the list / clears the search / closes
Scope {
    id: root

    function unknownSection(key: string): string {
        return `unknown section "${key}". Valid: all, ${Launcher.providers.map(p => p.key).join(", ")}`;
    }

    // qs -c legshell ipc call launcher toggle | open | close | toggleSection <key> | openSection <key>
    IpcHandler {
        target: "launcher"

        function toggle(): void { Launcher.toggle(); }
        function open(): void { Launcher.show(0); }
        function close(): void { Launcher.close(); }

        // A section by its key: apps, clipboard, notifications, hardware, settings.
        // toggleSection: opens on it; if the launcher is already open THERE, closes
        // (so one key opens and closes, e.g. Super+V → toggleSection clipboard).
        // "all" = the All tab
        function toggleSection(key: string): string {
            if (key !== "all" && !Launcher.providers.some(p => p.key === key)) return root.unknownSection(key);
            Launcher.toggleSection(key);
            return "ok";
        }
        function openSection(key: string): string {
            if (key !== "all" && !Launcher.providers.some(p => p.key === key)) return root.unknownSection(key);
            Launcher.showSection(key);
            return "ok";
        }
    }

    LazyLoader {
        active: Launcher.open

        PanelWindow {
            id: window

            screen: Screens.focused

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "qs-launcher"
            // Gives the keyboard up while the password dialog (polkit) is open:
            // something done from here may ask for it (Configurações → hora)
            WlrLayershell.keyboardFocus: Polkit.active ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
            color: "transparent"

            function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)); }

            // Grow with the text size (44 / 28 at the default 12px)
            readonly property int rowHeight: 20 + Theme.font.size.normal * 2
            readonly property int headerHeight: 18 + Theme.font.size.small
            // > 1 with text bigger than the default: the launcher grows with it
            readonly property real textScale: Math.max(1, Theme.font.size.normal / 12)

            // Recalculated on every keystroke, every filter change, and when the
            // sections' data changes (e.g. a new copy in the clipboard).
            readonly property var results: Launcher.results
            Binding { target: Launcher; property: "text"; value: search.text }
            readonly property var current: results[list.currentIndex] ?? null
            // No selected item (empty list) but a filtered section: the preview
            // is still that section's (e.g. "Nenhuma notificação" + Do not disturb).
            readonly property var currentProvider: current
                ? Launcher.providers[current.providerIndex]
                : Launcher.tabProvider
            // (Launcher.toggleSection needs it: in a shared tab, which part the cursor is in)
            Binding { target: Launcher; property: "currentProviderIndex"; value: window.current?.providerIndex ?? -1 }

            // ===== Navigation (skipping the headers) =====
            function firstSelectable(): int {
                return results.findIndex(r => !r.header);
            }
            // The first item of a provider (a shared tab's part), -1 = none
            function firstOf(providerIndex: int): int {
                return results.findIndex(r => !r.header && r.providerIndex === providerIndex);
            }
            // Super+Z with "Sistema" already open: the cursor jumps to Configurações
            Connections {
                target: Launcher
                function onJumpTo(providerIndex) {
                    const i = window.firstOf(providerIndex);
                    if (i < 0) return;
                    window.select(i);
                    window.atTop = false;
                    // Its header on top, so the part starts at the top of the list
                    list.positionViewAtIndex(Math.max(0, i - 1), ListView.Beginning);
                }
            }

            function move(step: int) {
                const n = results.length;
                if (n === 0) return;
                let i = list.currentIndex;
                for (let tries = 0; tries < n; tries++) {
                    i = (i + step + n) % n;
                    if (!results[i].header) {
                        select(i);
                        atTop = false;
                        return;
                    }
                }
            }

            // ↑/↓: through the list, or through the page's controls when the cursor is there
            function moveCursor(step: int) {
                if (Launcher.inPage) Launcher.navigate(current, step);
                else move(step);
            }

            // Selects index i and remembers WHICH item it is (by key), so the
            // selection can follow it when the list is recalculated.
            property string selectedKey: ""
            // Shift+Delete was pressed once: the next one (within 3 s) deletes everything
            property bool removeAllArmed: false
            Timer {
                id: disarmRemoveAll
                interval: 3000
                onTriggered: window.removeAllArmed = false
            }

            // true while the selection is "the top of the list" (just opened / switched
            // tab / typed, and not moved since): data refreshes keep it at the top
            // instead of following the old first item down (e.g. new clipboard entries).
            property bool atTop: true
            property string lastQuery: ""

            function select(i: int) {
                const key = results[i]?.key ?? "";
                if (key !== selectedKey) Launcher.leavePage();   // another item: the cursor is on the list
                list.currentIndex = i;
                selectedKey = key;
            }

            // The list changed:
            //   - typed / switched section → back to the first item
            //   - same search, only the data changed (the "X min ago" clock ticks
            //     every second, a new notification, a deleted item...) → keep the
            //     selection on the same item instead of jumping to the top
            onResultsChanged: {
                const query = `${Launcher.filter}|${search.text}`;
                if (query !== lastQuery) {
                    lastQuery = query;
                    Launcher.leavePage();
                    // Deferred too: if it ran now, the ListView would then apply the
                    // new model and shift currentIndex to "keep" the old item.
                    Qt.callLater(() => {
                        // Opened on a shared tab's part (Super+Z → Sistema, Configurações)
                        const part = Launcher.pendingProvider >= 0 ? firstOf(Launcher.pendingProvider) : -1;
                        Launcher.pendingProvider = -1;
                        if (part >= 0) {
                            select(part);
                            atTop = false;
                            list.positionViewAtIndex(Math.max(0, part - 1), ListView.Beginning);
                            return;
                        }
                        select(firstSelectable());
                        atTop = true;
                        list.positionViewAtBeginning();   // scroll back to the top too
                    });
                } else {
                    // Deferred: runs after the ListView has applied the new model.
                    Qt.callLater(restoreSelection);
                }
            }

            function restoreSelection() {
                if (atTop) {
                    select(firstSelectable());
                    list.positionViewAtBeginning();
                    return;
                }
                const same = results.findIndex(r => r.key === selectedKey);
                if (same >= 0) return select(same);

                // The item is gone (e.g. deleted): stay at the same position, which
                // is now the next item (or the previous one, at the end of the list).
                const n = results.length;
                const start = Math.max(0, Math.min(list.currentIndex, n - 1));
                for (let i = start; i < n; i++) if (!results[i].header) return select(i);
                for (let i = start - 1; i >= 0; i--) if (!results[i].header) return select(i);
                select(-1);
            }

            // ===== Background: clicking outside closes =====
            Rectangle {
                id: dim
                anchors.fill: parent
                // 0.15: below the Hyprland blur rule's ignore_alpha (0.20), so the
                // screen behind the launcher dims but doesn't blur.
                color: Qt.alpha("black", 0.15)

                MouseArea {
                    anchors.fill: parent
                    onClicked: Launcher.close()
                }
            }

            // ===== The mouse pointer, hidden while it doesn't move =====
            // Opened from the keyboard, the pointer would sit over the list:
            // rows scrolling under it would take the hover. So it starts
            // hidden, with this on top of everything (nothing under it gets
            // the hover); the first REAL move brings it back and this goes
            // away. (Clicks go through it: it takes no buttons.)
            MouseArea {
                id: pointerHider
                property var first: null   // where the pointer was when it got here
                anchors.fill: parent
                z: 1000
                visible: true
                acceptedButtons: Qt.NoButton
                hoverEnabled: true
                cursorShape: Qt.BlankCursor
                // Arriving (the window opening under it) isn't moving
                onPositionChanged: mouse => {
                    if (first === null) first = Qt.point(mouse.x, mouse.y);
                    else if (mouse.x !== first.x || mouse.y !== first.y) visible = false;
                }
            }

            // ===== Panel =====
            Rectangle {
                id: panel

                // FIXED size (Configurações → Posição → Launcher): growing and
                // shrinking with the content moved things under the mouse. The list
                // and the preview scroll inside (the list's share: launcherList). 0 in Preferences = the default:
                // 1040 wide (room for the tabs + the key hints) and 440 px of list,
                // both growing with bigger text.
                // Everything that isn't the list/preview (tabs, search, footer, margins)
                readonly property real chrome: mainColumn.implicitHeight + Theme.spacing.md * 2
                readonly property int defaultWidth: Math.round(1040 * window.textScale)
                readonly property int defaultHeight: Math.round(chrome + 440 * window.textScale)
                onDefaultWidthChanged: Launcher.defaultWidth = defaultWidth
                onDefaultHeightChanged: Launcher.defaultHeight = defaultHeight
                Component.onCompleted: {
                    Launcher.defaultWidth = defaultWidth;
                    Launcher.defaultHeight = defaultHeight;
                }

                // Kept inside the screen (with a small margin)
                width: window.clamp(Preferences.launcherWidth || defaultWidth, Preferences.minLauncherWidth, window.width - 32)
                height: window.clamp(Preferences.launcherHeight || defaultHeight, Preferences.minLauncherHeight, window.height - 32)

                // Centered / near the top (clear of the bar) / where it was dragged to
                readonly property var custom: Preferences.launcherPosition === "custom" ? Preferences.customPosition("launcher") : null
                readonly property int barTop: Preferences.barShown(window.screen?.name ?? "")
                    && Preferences.barPositionOf(window.screen?.name ?? "") === "top" ? Theme.bar.height : 0
                x: custom ? window.clamp(custom.x, 0, window.width - width) : Math.round((window.width - width) / 2)
                y: custom ? window.clamp(custom.y, 0, window.height - height)
                    : Preferences.launcherPosition === "top" ? barTop + Theme.panels.launcherTopOffset
                    : Math.round((window.height - height) / 2)
                radius: Theme.radius.lg
                color: Theme.colors.panel
                border.width: 1
                border.color: Qt.alpha(Theme.colors.outline, 0.5)
                clip: true

                PanelEnter { target: panel; backdrop: dim; running: true }

                MouseArea { anchors.fill: parent } // clicking inside doesn't close

                ColumnLayout {
                    id: mainColumn
                    anchors { fill: parent; margins: Theme.spacing.md }
                    spacing: Theme.spacing.sm

                    // ===== Tabs (top) =====
                    // Each shows the key that opens it (the same as binds.lua: with
                    // the launcher open, that key switches to the tab — or closes the
                    // launcher if it's already on it).
                    // They fit any launcher width, step by step (tabs.level):
                    //   2 = name + key on every tab
                    //   1 = names; the key only on the active tab
                    //   0 = icons; name + key only on the active tab
                    // What a tab hides shows in a tip on hover (tabTip, below). The
                    // row never grows past the panel: a too-wide row would stretch the
                    // whole layout (list, preview, hints) past the right edge.
                    Item {
                        id: tabs
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        implicitHeight: Theme.font.size.small + 16
                        clip: true   // last resort: not even the icons fit

                        // [All, Apps, Clipboard, ...] with the key that opens each one
                        readonly property var model: [{ name: I18n.t("Todos"), icon: "search", shortcut: Launcher.allShortcut }]
                            .concat(Launcher.tabs.map(t => ({ name: t.name, icon: t.icon, shortcut: t.shortcut })))

                        // The widest step that fits (from each tab's measured widths,
                        // not its current one: no loop)
                        readonly property int level: {
                            const items = [];
                            for (let i = 0; i < tabRepeater.count; i++) {
                                const t = tabRepeater.itemAt(i);
                                if (t) items.push(t);
                            }
                            const gaps = tabRow.spacing * Math.max(0, items.length - 1);
                            const total = w => items.reduce((sum, t) => sum + w(t), gaps);
                            if (total(t => t.fullWidth) <= width) return 2;
                            if (total(t => t.active ? t.fullWidth : t.nameWidth) <= width) return 1;
                            return 0;
                        }

                        property Item hovered: null

                        Row {
                            id: tabRow
                            spacing: Theme.spacing.sm

                            Repeater {
                                id: tabRepeater
                                model: tabs.model

                                delegate: Rectangle {
                                    id: tab

                                    required property var modelData
                                    required property int index

                                    readonly property bool active: Launcher.filter === index
                                    readonly property bool showName: active || tabs.level >= 1
                                    readonly property bool showKey: keyText.text !== "" && (active || tabs.level >= 2)

                                    // Width with icon only / + name / + name and key
                                    readonly property real iconWidth: Theme.spacing.md * 2 + tabIcon.size
                                    readonly property real nameWidth: iconWidth + tabContent.spacing + nameText.implicitWidth
                                    readonly property real fullWidth: nameWidth + (keyText.text !== "" ? tabContent.spacing + keyText.implicitWidth : 0)

                                    // Grows/shrinks smoothly; the name and key are always laid out
                                    // in a row from the left and the tab's edge (clip) uncovers or
                                    // covers them as it moves, while they fade in/out
                                    width: showKey ? fullWidth : showName ? nameWidth : iconWidth
                                    Behavior on width { Anim { duration: Theme.anim.fast } }
                                    clip: true
                                    height: tabs.implicitHeight
                                    radius: Theme.radius.pill(height)
                                    color: active ? Qt.alpha(Theme.colors.primary, 0.2)
                                         : tabMouse.containsMouse ? Theme.colors.surfaceVariant
                                         : Qt.alpha(Theme.colors.surfaceVariant, 0)
                                    Behavior on color { ColorAnim { duration: Theme.anim.fast } }

                                    Row {
                                        id: tabContent
                                        anchors { left: parent.left; leftMargin: Theme.spacing.md; verticalCenter: parent.verticalCenter }
                                        spacing: Theme.spacing.xs

                                        Icon {
                                            id: tabIcon
                                            anchors.verticalCenter: parent.verticalCenter
                                            name: tab.modelData.icon
                                            size: 12
                                            color: tab.active ? Theme.colors.primary : Theme.colors.surfaceVariantText
                                        }
                                        BarText {
                                            id: nameText
                                            anchors.verticalCenter: parent.verticalCenter
                                            opacity: tab.showName ? 1 : 0
                                            Behavior on opacity { Anim { duration: Theme.anim.fast } }
                                            text: tab.modelData.name
                                            font.pixelSize: Theme.font.size.small
                                            color: tab.active ? Theme.colors.primary : Theme.colors.surfaceVariantText
                                        }
                                        BarText {
                                            id: keyText
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: text !== ""
                                            opacity: tab.showKey ? 1 : 0
                                            Behavior on opacity { Anim { duration: Theme.anim.fast } }
                                            text: tab.modelData.shortcut ?? ""
                                            bold: false
                                            font.pixelSize: Theme.font.size.small
                                            color: Theme.colors.outline
                                        }
                                    }

                                    MouseArea {
                                        id: tabMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Launcher.filter = tab.index
                                        onContainsMouseChanged: {
                                            if (containsMouse) tabs.hovered = tab;
                                            else if (tabs.hovered === tab) tabs.hovered = null;
                                        }
                                    }
                                    Component.onDestruction: if (tabs.hovered === tab) tabs.hovered = null
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: Qt.alpha(Theme.colors.outline, 0.3)
                    }

                    // ===== Results + preview =====
                    RowLayout {
                        id: resultsRow
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        // Takes all the height the rest leaves (0 here = not counted in "chrome")
                        Layout.preferredHeight: 0
                        spacing: Theme.spacing.md

                        // Item list: Preferences.launcherList % of the width (Configurações →
                        // Posição → Tamanho e posição…, the line between the two halves);
                        // the preview gets the rest. (From the panel's width, not this
                        // row's: no loop through the layout)
                        ColumnLayout {
                            Layout.preferredWidth: Math.round((panel.width - Theme.spacing.md * 2 - resultsRow.spacing * 2 - 1)
                                                              * Preferences.launcherList / 100)
                            Layout.maximumWidth: Layout.preferredWidth
                            Layout.fillHeight: true
                            spacing: Theme.spacing.sm

                            // The tab's own bar above the list (Provider.listBar:
                            // Notificações' grouping and filter)
                            // (hidden while it has nothing to show: its "wanted")
                            Loader {
                                id: listBar
                                Layout.fillWidth: true
                                readonly property Component bar: Launcher.tabProvider?.listBar ?? null
                                active: bar !== null
                                visible: active && (item?.wanted ?? true)
                                sourceComponent: bar
                                Binding { target: listBar.item; property: "provider"; value: Launcher.tabProvider; when: listBar.item !== null }
                            }

                            ListView {
                                id: list

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds

                                // objectProp "key": the ScriptModel recognizes "the same item"
                                // between searches by its key (and doesn't recreate it needlessly).
                                model: ScriptModel {
                                    values: window.results
                                    objectProp: "key"
                                }

                                // The cursor. Hidden while it's in the page (only ONE shows).
                                highlight: Rectangle {
                                    opacity: Launcher.inPage ? 0 : 1
                                    Behavior on opacity { Anim { duration: Theme.anim.fast } }
                                    radius: Theme.radius.md
                                    color: Theme.colors.surfaceVariant
                                    border.width: 1
                                    border.color: Qt.alpha(Theme.colors.primary, 0.5)
                                }
                                highlightMoveDuration: Theme.anim.fast
                                highlightResizeDuration: 0

                                delegate: Item {
                                    id: row

                                    required property var modelData
                                    required property int index

                                    readonly property bool isHeader: modelData.header
                                    readonly property string iconSource: modelData.iconSource ?? ""

                                    width: ListView.view.width
                                    height: isHeader ? window.headerHeight : window.rowHeight

                                    // --- Section header ---
                                    RowLayout {
                                        visible: row.isHeader
                                        anchors { fill: parent; leftMargin: Theme.spacing.sm; topMargin: Theme.spacing.sm }
                                        spacing: Theme.spacing.sm

                                        Icon {
                                            name: row.modelData.icon ?? ""
                                            size: 12
                                            color: Theme.colors.outline
                                        }
                                        BarText {
                                            Layout.fillWidth: true
                                            text: (row.modelData.title ?? "").toUpperCase()
                                            font.pixelSize: Theme.font.size.small
                                            font.letterSpacing: 1
                                            color: Theme.colors.outline
                                        }
                                    }

                                    // --- Item ---
                                    RowLayout {
                                        visible: !row.isHeader
                                        anchors { fill: parent; leftMargin: Theme.spacing.md; rightMargin: Theme.spacing.md }
                                        spacing: Theme.spacing.md

                                        // Fixed 28×28: the layout must never squeeze it. A squeezed
                                        // icon gets drawn at 1-2 px, and SVGs with filters (e.g.
                                        // Btrfs Assistant's) then make Qt warn "requested buffer
                                        // size is too big".
                                        Item {
                                            implicitWidth: 28
                                            implicitHeight: 28
                                            Layout.minimumWidth: 28
                                            Layout.minimumHeight: 28

                                            IconImage {
                                                anchors.centerIn: parent
                                                implicitSize: 28
                                                visible: row.iconSource !== ""
                                                source: row.iconSource
                                            }
                                            // A character instead of an icon (emojis)
                                            Text {
                                                anchors.centerIn: parent
                                                visible: text !== ""
                                                text: row.modelData.glyph ?? ""
                                                font.family: "Noto Color Emoji"
                                                font.pixelSize: 22
                                            }
                                            Icon {
                                                anchors.centerIn: parent
                                                visible: row.iconSource === "" && !row.modelData.glyph
                                                name: row.modelData.icon ?? ""
                                                size: 20
                                                color: Theme.colors.primary
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 0

                                            BarText {
                                                Layout.fillWidth: true
                                                text: row.modelData.title ?? ""
                                                // The item whose page has the cursor: its name in the accent color
                                                color: Launcher.inPage && row.ListView.isCurrentItem ? Theme.colors.primary : Theme.colors.surfaceText
                                                textFormat: Text.PlainText
                                                elide: Text.ElideRight
                                                maximumLineCount: 1
                                            }
                                            BarText {
                                                Layout.fillWidth: true
                                                visible: text !== ""
                                                text: row.modelData.subtitle ?? ""
                                                bold: false
                                                elide: Text.ElideRight
                                                font.pixelSize: Theme.font.size.small
                                                color: Theme.colors.surfaceVariantText
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: rowMouse
                                        anchors.fill: parent
                                        enabled: !row.isHeader
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        // Only follows the mouse when it REALLY moves (see Launcher.pointerMoved)
                                        onPositionChanged: mouse => {
                                            if (Launcher.pointerMoved(rowMouse, mouse.x, mouse.y)) {
                                                window.select(row.index);
                                                Launcher.leavePage();
                                                window.atTop = false;
                                            }
                                        }
                                        onClicked: mouse => {
                                            window.select(row.index);
                                            Launcher.leavePage();
                                            Launcher.activate(row.modelData, mouse.modifiers & Qt.ShiftModifier);
                                        }
                                    }
                                }

                                // Nothing found
                                BarText {
                                    anchors.centerIn: parent
                                    visible: list.count === 0
                                    text: I18n.t("Nada encontrado")
                                    bold: false
                                    color: Theme.colors.outline
                                }
                            }
                        }

                        // Separator
                        Rectangle {
                            Layout.fillHeight: true
                            implicitWidth: 1
                            color: Qt.alpha(Theme.colors.outline, 0.3)
                        }

                        // Preview: the selected item's provider decides what to show
                        Loader {
                            id: preview
                            Layout.fillWidth: true
                            // Takes the space LEFT by the list, whatever its content wants
                            // (without this, a wide page pushes past the panel's right edge).
                            Layout.preferredWidth: 1
                            Layout.fillHeight: true
                            Layout.margins: Theme.spacing.sm
                            sourceComponent: window.currentProvider?.preview ?? null
                        }

                        // The Loader creates the component; the Binding hands it the current item.
                        Binding {
                            target: preview.item
                            property: "entry"
                            value: window.current
                            when: preview.item !== null
                        }
                    }

                    // ===== Separator between the lists and the bottom part =====
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: Qt.alpha(Theme.colors.outline, 0.3) // same color as the vertical separator
                    }

                    // ===== Key hints =====
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacing.sm

                        // Cut with "…" if needed. (A fixed-width text here would stretch
                        // the whole panel's layout past its edge — and the page area with it.)
                        BarText {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            horizontalAlignment: Text.AlignRight
                            elide: Text.ElideRight
                            text: window.removeAllArmed
                                ? I18n.t("⇧⌦ de novo para apagar TUDO desta seção (esc cancela)")
                                : Launcher.inPage
                                ? I18n.t("⇧←→ seções") + "   " + (window.currentProvider?.pageHint ?? "")
                                : I18n.t("⇧←→ seções") + "   " + (window.current?.hint ?? window.currentProvider?.hint ?? "") + "   " + I18n.t("esc sair")
                            color: window.removeAllArmed ? Theme.colors.error : Theme.colors.outline
                            bold: false
                            font.pixelSize: Theme.font.size.small
                        }
                    }

                    // ===== Search (at the bottom) =====
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 44
                        radius: Theme.radius.md
                        color: Theme.colors.surfaceVariant

                        RowLayout {
                            anchors { fill: parent; leftMargin: Theme.spacing.lg; rightMargin: Theme.spacing.lg }
                            spacing: Theme.spacing.md

                            Icon {
                                name: Launcher.filter === 0 ? "search" : Launcher.tabs[Launcher.filter - 1]?.icon ?? "search"
                                color: Theme.colors.primary
                            }

                            TextInput {
                                id: search
                                Layout.fillWidth: true
                                focus: true

                                // Back from a page's text field (an "input" row)
                                Connections {
                                    target: Launcher
                                    function onFocusSearch() { search.forceActiveFocus(); }
                                }
                                color: Theme.colors.surfaceText
                                selectionColor: Qt.alpha(Theme.colors.primary, 0.4)
                                font.family: Theme.font.family
                                font.pixelSize: Theme.font.size.large
                                clip: true

                                BarText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: search.text === ""
                                    text: Launcher.filter === 0
                                        ? I18n.t("Buscar…   / arquivos   ? atalhos   > comando")
                                        : I18n.t("Buscar em %1…", Launcher.tabs[Launcher.filter - 1]?.name ?? "")
                                    bold: false
                                    font.pixelSize: Theme.font.size.large
                                    color: Theme.colors.outline
                                }

                                Keys.onPressed: event => {
                                    const ctrl = event.modifiers & Qt.ControlModifier;
                                    const shift = event.modifiers & Qt.ShiftModifier;
                                    const horizontal = event.key === Qt.Key_Left || event.key === Qt.Key_Right;
                                    const step = event.key === Qt.Key_Right || event.key === Qt.Key_Down ? 1 : -1;

                                    if (Launcher.menu?.visible && Launcher.menu.handleKey(event)) {
                                        // a select's list is open: ↑↓ ⏎ esc are for it
                                    } else if (event.key === Qt.Key_Escape && window.removeAllArmed) {
                                        window.removeAllArmed = false;   // cancels "delete everything"
                                    } else if (event.key === Qt.Key_Escape) {
                                        if (Launcher.inPage) Launcher.leavePage();
                                        else if (search.text !== "") search.text = "";
                                        else Launcher.close();
                                    } else if (!Launcher.inPage && Launcher.tabProvider?.handleKey(event)) {
                                        // the tab's own keys (Notificações: Ctrl+G / Ctrl+F)
                                    } else if (shift && !ctrl && horizontal) {
                                        // ⇧←/⇧→ switch sections (the text cursor still moves with Home/End and the mouse)
                                        Launcher.cycleFilter(step);
                                    } else if (!shift && !ctrl && horizontal) {
                                        if (Launcher.inPage) {
                                            // In the page: adjust the control; on one that doesn't adjust, ← = back to the list
                                            if (Launcher.canAdjust(window.current, step)) Launcher.adjust(window.current, step);
                                            else if (step < 0) Launcher.leavePage();
                                        } else if (step < 0 || !Launcher.enterPage(window.current)) {
                                            Launcher.adjust(window.current, step);   // items without a page (Mídia: ±10 s)
                                        }
                                    } else if (shift && !ctrl && !Launcher.inPage && (event.key === Qt.Key_Up || event.key === Qt.Key_Down)) {
                                        Launcher.navigate(window.current, step);   // Mídia: previous/next track
                                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                        Launcher.activate(window.current, shift);
                                    } else if (shift && event.key === Qt.Key_Delete) {
                                        // Everything — only on the 2nd press within 3 s
                                        if (!Launcher.canRemoveAll(window.current)) return;
                                        if (window.removeAllArmed) {
                                            window.removeAllArmed = false;
                                            Launcher.removeAll(window.current);
                                        } else {
                                            window.removeAllArmed = true;
                                            disarmRemoveAll.restart();
                                        }
                                    } else if (event.key === Qt.Key_Delete && !ctrl
                                               && search.cursorPosition === search.text.length) {
                                        // One item. (With the cursor in the middle of the typed
                                        // text, Delete still deletes the letter after it.)
                                        Launcher.remove(window.current);
                                    } else if (ctrl && event.key === Qt.Key_P) {
                                        Launcher.pin(window.current);   // Clipboard: pin / unpin
                                    } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab || (ctrl && event.key === Qt.Key_J)) {
                                        window.moveCursor(1);
                                    } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || (ctrl && event.key === Qt.Key_K)) {
                                        window.moveCursor(-1);
                                    } else {
                                        return; // regular key: the TextInput types it
                                    }
                                    event.accepted = true;
                                }
                            }
                        }
                    }
                }

                // ===== Tab tip =====
                // Name and key of the hovered tab when the tab itself hides them
                // (narrow launcher). Here, outside the tab row, which clips.
                Rectangle {
                    id: tabTip
                    readonly property Item tab: tabs.hovered
                    visible: tab !== null && (!tab.showName || (!tab.showKey && tab.modelData.shortcut))
                    // (mapToItem isn't a binding: recomputed when the hovered tab changes)
                    readonly property point at: tab ? tab.mapToItem(panel, tab.width / 2, tab.height) : Qt.point(0, 0)
                    x: window.clamp(Math.round(at.x - width / 2), Theme.spacing.sm, panel.width - width - Theme.spacing.sm)
                    y: Math.round(at.y + Theme.spacing.xs)
                    z: 10
                    width: tipContent.implicitWidth + Theme.spacing.md * 2
                    height: tipContent.implicitHeight + Theme.spacing.xs * 2 + 4
                    radius: Theme.radius.md
                    color: Theme.colors.surfaceVariant
                    border.width: 1
                    border.color: Qt.alpha(Theme.colors.outline, 0.5)

                    Row {
                        id: tipContent
                        anchors.centerIn: parent
                        spacing: Theme.spacing.sm

                        BarText {
                            text: tabTip.tab?.modelData.name ?? ""
                            font.pixelSize: Theme.font.size.small
                        }
                        BarText {
                            visible: text !== ""
                            text: tabTip.tab?.modelData.shortcut ?? ""
                            bold: false
                            font.pixelSize: Theme.font.size.small
                            color: Theme.colors.outline
                        }
                    }
                }
            }
        }
    }
}
