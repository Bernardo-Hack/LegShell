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
import qs.launcher.rows

Scope {
    id: root

    function unknownSection(key: string): string {
        return `unknown section "${key}". Valid: all, ${Launcher.providers.map(p => p.key).join(", ")}`;
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void { Launcher.toggle(); }
        function open(): void { Launcher.show(0); }
        function close(): void { Launcher.close(); }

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
            WlrLayershell.keyboardFocus: Polkit.active ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
            color: "transparent"
            // Hidden the moment it closes, before anything else reacts. Closing
            // already empties the results (Launcher.qml) and resets the pages,
            // and the window is only deleted a moment later: it drew one more
            // frame with an empty panel, and Hyprland faded THAT out (the
            // content vanished before the panel).
            visible: Launcher.open

            function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)); }

            readonly property int rowHeight: 20 + Theme.font.size.normal * 2
            readonly property int headerHeight: 18 + Theme.font.size.small
            readonly property real textScale: Math.max(1, Theme.font.size.normal / 12)

            // Hover hints of the pages (the (i) next to a setting's title)
            WindowTip { host: window }

            readonly property var results: Launcher.results
            Binding { target: Launcher; property: "text"; value: search.text }
            readonly property var current: results[list.currentIndex] ?? null
            readonly property var currentProvider: current
                ? Launcher.providers[current.providerIndex]
                : Launcher.tabProvider
            Binding { target: Launcher; property: "currentProviderIndex"; value: window.current?.providerIndex ?? -1 }
            Binding { target: Launcher; property: "currentKey"; value: window.selectedKey }

            function firstSelectable(): int {
                return results.findIndex(r => !r.header);
            }
            function firstOf(providerIndex: int): int {
                return results.findIndex(r => !r.header && r.providerIndex === providerIndex);
            }
            Connections {
                target: Launcher
                function onJumpTo(providerIndex) {
                    const i = window.firstOf(providerIndex);
                    if (i < 0) return;
                    window.select(i);
                    window.atTop = false;
                    list.positionViewAtIndex(Math.max(0, i - 1), ListView.Beginning);
                }
                function onJumpToItem(key) { window.selectKey(key); }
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

            function moveCursor(step: int) {
                if (Launcher.inPage) Launcher.navigate(current, step);
                else move(step);
            }

            property string selectedKey: ""
            property bool removeAllArmed: false
            Timer {
                id: disarmRemoveAll
                interval: 3000
                onTriggered: window.removeAllArmed = false
            }

            property bool atTop: true
            property string lastQuery: ""

            // Selects the item with this key (Launcher.showItem); false = not in the list
            function selectKey(key: string): bool {
                const i = results.findIndex(r => r.key === key);
                if (i < 0) return false;
                select(i);
                atTop = false;
                list.positionViewAtIndex(Math.max(0, i - 1), ListView.Beginning);
                return true;
            }

            function select(i: int) {
                const key = results[i]?.key ?? "";
                if (key !== selectedKey) Launcher.leavePage();
                list.currentIndex = i;
                selectedKey = key;
            }

            onResultsChanged: {
                const query = `${Launcher.filter}|${search.text}`;
                if (query !== lastQuery) {
                    lastQuery = query;
                    Launcher.leavePage();
                    Qt.callLater(() => {
                        const item = Launcher.pendingItem;
                        Launcher.pendingItem = "";
                        if (item && selectKey(item)) {
                            Launcher.pendingProvider = -1;
                            return;
                        }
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
                        list.positionViewAtBeginning();
                    });
                } else {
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

                const n = results.length;
                const start = Math.max(0, Math.min(list.currentIndex, n - 1));
                for (let i = start; i < n; i++) if (!results[i].header) return select(i);
                for (let i = start - 1; i >= 0; i--) if (!results[i].header) return select(i);
                select(-1);
            }

            Rectangle {
                id: dim
                anchors.fill: parent
                color: Qt.alpha("black", 0.15)

                MouseArea {
                    anchors.fill: parent
                    onClicked: Launcher.close()
                }
            }

            MouseArea {
                id: pointerHider
                property var first: null
                anchors.fill: parent
                z: 1000
                visible: true
                acceptedButtons: Qt.NoButton
                hoverEnabled: true
                cursorShape: Qt.BlankCursor
                onPositionChanged: mouse => {
                    if (first === null) first = Qt.point(mouse.x, mouse.y);
                    else if (mouse.x !== first.x || mouse.y !== first.y) visible = false;
                }
            }

            Surface {
                id: panel
                // (the dimmed screen is in this window: see Surface.backdrop)
                backdrop: dim.color.a

                readonly property real chrome: mainColumn.implicitHeight + Theme.spacing.md * 2
                readonly property int defaultWidth: Math.round(1040 * window.textScale)
                readonly property int defaultHeight: Math.round(chrome + 440 * window.textScale)
                onDefaultWidthChanged: Launcher.defaultWidth = defaultWidth
                onDefaultHeightChanged: Launcher.defaultHeight = defaultHeight
                Component.onCompleted: {
                    Launcher.defaultWidth = defaultWidth;
                    Launcher.defaultHeight = defaultHeight;
                }

                width: window.clamp(Preferences.launcherWidth || defaultWidth, Preferences.minLauncherWidth, window.width - 32)
                height: window.clamp(Preferences.launcherHeight || defaultHeight, Preferences.minLauncherHeight, window.height - 32)

                readonly property var custom: Preferences.launcherPosition === "custom" ? Preferences.customPosition("launcher") : null
                readonly property int barTop: Preferences.barShown(window.screen?.name ?? "")
                    && Preferences.barPositionOf(window.screen?.name ?? "") === "top" ? Theme.bar.heightOf(window.screen?.name ?? "") : 0
                x: custom ? window.clamp(custom.x, 0, window.width - width) : Math.round((window.width - width) / 2)
                y: custom ? window.clamp(custom.y, 0, window.height - height)
                    : Preferences.launcherPosition === "top" ? barTop + Theme.panels.launcherTopOffset
                    : Math.round((window.height - height) / 2)
                radius: Theme.radius.lg
                clipContent: true

                PanelEnter { target: panel; backdrop: dim; running: true }

                MouseArea { anchors.fill: parent }

                ColumnLayout {
                    id: mainColumn
                    anchors { fill: parent; margins: Theme.spacing.md }
                    spacing: Theme.spacing.sm

                    Item {
                        id: tabs
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        implicitHeight: Theme.font.size.small + 16
                        clip: true

                        readonly property var model: [{ name: I18n.t("Todos"), icon: "search", shortcut: Launcher.allShortcut }]
                            .concat(Launcher.tabs.map(t => ({ name: t.name, icon: t.icon, shortcut: t.shortcut })))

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

                                    readonly property real iconWidth: Theme.spacing.md * 2 + tabIcon.size
                                    readonly property real nameWidth: iconWidth + tabContent.spacing + nameText.implicitWidth
                                    readonly property real fullWidth: nameWidth + (keyText.text !== "" ? tabContent.spacing + keyText.implicitWidth : 0)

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

                    RowLayout {
                        id: resultsRow
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredHeight: 0
                        spacing: Theme.spacing.md

                        ColumnLayout {
                            Layout.preferredWidth: Math.round((panel.width - Theme.spacing.md * 2 - resultsRow.spacing * 2 - 1)
                                                              * Preferences.launcherList / 100)
                            Layout.maximumWidth: Layout.preferredWidth
                            Layout.fillHeight: true
                            spacing: Theme.spacing.sm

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

                                model: ScriptModel {
                                    values: window.results
                                    objectProp: "key"
                                }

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

                                    RowLayout {
                                        visible: !row.isHeader
                                        anchors { fill: parent; leftMargin: Theme.spacing.md; rightMargin: Theme.spacing.md }
                                        spacing: Theme.spacing.md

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

                                    // Scroll over a row with a level (an app's or a player's
                                    // volume): ±5% per notch, instead of scrolling the list
                                    WheelStep {
                                        enabled: Launcher.canWheel(row.modelData)
                                        onStepped: step => Launcher.wheelAdjust(row.modelData, step)
                                    }

                                    MouseArea {
                                        id: rowMouse
                                        anchors.fill: parent
                                        enabled: !row.isHeader
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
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

                                BarText {
                                    anchors.centerIn: parent
                                    visible: list.count === 0
                                    text: I18n.t("Nada encontrado")
                                    bold: false
                                    color: Theme.colors.outline
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillHeight: true
                            implicitWidth: 1
                            color: Qt.alpha(Theme.colors.outline, 0.3)
                        }

                        Loader {
                            id: preview
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.fillHeight: true
                            Layout.margins: Theme.spacing.sm
                            sourceComponent: window.currentProvider?.preview ?? null
                        }

                        Binding {
                            target: preview.item
                            property: "entry"
                            value: window.current
                            when: preview.item !== null
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: Qt.alpha(Theme.colors.outline, 0.3)
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacing.sm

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
                                    } else if (event.key === Qt.Key_Escape && window.removeAllArmed) {
                                        window.removeAllArmed = false;
                                    } else if (event.key === Qt.Key_Escape) {
                                        if (Launcher.inPage) Launcher.leavePage();
                                        else if (search.text !== "") search.text = "";
                                        else Launcher.close();
                                    } else if (!Launcher.inPage && Launcher.tabProvider?.handleKey(event)) {
                                    } else if (shift && !ctrl && horizontal) {
                                        Launcher.cycleFilter(step);
                                    } else if (!shift && !ctrl && horizontal) {
                                        if (Launcher.inPage) {
                                            if (Launcher.canAdjust(window.current, step)) Launcher.adjust(window.current, step);
                                            else if (step < 0) Launcher.leavePage();
                                        } else if (step < 0 || !Launcher.enterPage(window.current)) {
                                            Launcher.adjust(window.current, step);
                                        }
                                    } else if (shift && !ctrl && !Launcher.inPage && (event.key === Qt.Key_Up || event.key === Qt.Key_Down)) {
                                        Launcher.navigate(window.current, step);
                                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                        Launcher.activate(window.current, shift);
                                    } else if (shift && event.key === Qt.Key_Delete) {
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
                                        Launcher.remove(window.current);
                                    } else if (ctrl && event.key === Qt.Key_P) {
                                        Launcher.pin(window.current);
                                    } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab || (ctrl && event.key === Qt.Key_J)) {
                                        window.moveCursor(1);
                                    } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || (ctrl && event.key === Qt.Key_K)) {
                                        window.moveCursor(-1);
                                    } else {
                                        return;
                                    }
                                    event.accepted = true;
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    id: tabTip
                    readonly property Item tab: tabs.hovered
                    visible: tab !== null && (!tab.showName || (!tab.showKey && tab.modelData.shortcut))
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
