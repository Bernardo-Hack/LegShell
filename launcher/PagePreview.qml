import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services

// Page of a "paged" section (Hardware, Configurações): every control of the
// selected category (the rows come from the provider's rows(), see PagedProvider).
//
// When the launcher's cursor is in the page (→ / ⏎ from the list), the control
// it's on gets the highlight; ↑↓ move it, ←→ and ⏎ act on it.
// With the mouse: move over a row to put the cursor there, drag the sliders, use the buttons.
ColumnLayout {
    id: root

    property var entry // selected category (from the launcher)

    readonly property var provider: entry?.provider ?? null
    readonly property string kind: entry?.kind ?? ""
    // The provider needs to know which page is on screen (focusAt from the mouse)
    Binding { target: root.provider; property: "pageKind"; value: root.kind; when: root.provider !== null }

    // New category → focus its first control
    onKindChanged: provider?.resetFocus(kind)
    Component.onCompleted: provider?.resetFocus(kind)

    spacing: Theme.spacing.md

    // ===== Page title =====
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.md
        visible: root.entry !== null

        Icon {
            name: root.entry?.icon ?? ""
            size: 22
            color: Theme.colors.primary
        }
        BarText {
            Layout.fillWidth: true
            text: root.entry?.title ?? ""
            font.pixelSize: Theme.font.size.large
        }
    }

    // ===== Rows (scrolls if they don't fit) =====
    Flickable {
        id: flick
        Layout.fillWidth: true
        Layout.fillHeight: true
        // Wants all its rows (so the launcher can grow to fit them); if there's
        // less room, it scrolls.
        Layout.preferredHeight: column.implicitHeight
        contentHeight: column.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        // A Flow, not a column: rows with `half: "left" | "right"` take half the
        // width and sit side by side (Aparência: Fonte das cores | Modo)
        Flow {
            id: column
            width: flick.width
            spacing: Theme.spacing.xs

            Repeater {
                id: repeater

                // objectProp "key": the same row (same device) keeps its delegate
                // when the list is recalculated, so a slider being dragged survives.
                model: ScriptModel {
                    values: root.provider ? root.provider.rowsOf(root.kind) : []
                    objectProp: "key"
                }

                delegate: Loader {
                    id: rowLoader

                    required property var modelData
                    required property int index

                    // (floor: two halves + the gap never add up to more than the width)
                    width: modelData.half ? Math.floor((column.width - column.spacing) / 2) : column.width
                    // "choice" rows with style "tiles" are drawn as big buttons,
                    // with style "select" as one line with a drop-down list
                    sourceComponent: modelData.type === "choice" && modelData.style === "tiles" ? tilesRow
                        : modelData.type === "choice" && modelData.style === "select" ? selectRow : ({
                        label: labelRow,
                        choice: choiceRow,
                        palette: paletteRow,
                        wallpaper: wallpaperRow,
                        font: fontRow,
                        fontsize: fontSizeRow,
                        radius: radiusRow,
                        opacity: opacityRow,
                        temperature: temperatureRow,
                        time: timeRow,
                        input: inputRow,
                        note: noteRow,
                        meters: metersRow,
                        audio: audioRow,
                        brightness: brightnessRow,
                        action: actionRow
                    })[modelData.type] ?? null

                    // Hand the row data to the loaded component
                    Binding { target: rowLoader.item; property: "row"; value: rowLoader.modelData; when: rowLoader.item !== null }
                    Binding { target: rowLoader.item; property: "rowIndex"; value: rowLoader.index; when: rowLoader.item !== null }
                }
            }
        }

        // Keep the focused control on screen when moving with ↑/↓
        Connections {
            target: root.provider
            function onFocusRowChanged() {
                const item = repeater.itemAt(root.provider.focusRow);
                if (!item) return;
                if (item.y < flick.contentY) flick.contentY = item.y;
                else if (item.y + item.height > flick.contentY + flick.height)
                    flick.contentY = item.y + item.height - flick.height;
            }
        }
    }

    // ===== Row components =====

    // Slider + percentage, with an optional mute button in front
    component LevelControl: RowLayout {
        id: level
        property real value
        property bool muted
        property bool canMute: true
        property string icon
        property string mutedIcon
        property string valueText: Math.round(value * 100) + "%"   // e.g. "4500K" for the temperature
        signal moved(real value)
        signal toggleMute

        Layout.fillWidth: true
        spacing: Theme.spacing.md

        IconButton {
            visible: level.canMute
            icon: level.muted ? level.mutedIcon : level.icon
            iconColor: level.muted ? Theme.colors.error : Theme.colors.surfaceText
            onClicked: level.toggleMute()
        }
        Slider {
            Layout.fillWidth: true
            value: level.value
            muted: level.muted
            onMoved: v => level.moved(v)
        }
        BarText {
            Layout.preferredWidth: 48
            horizontalAlignment: Text.AlignRight
            text: level.valueText
            color: level.muted ? Theme.colors.outline : Theme.colors.surfaceText
        }
    }

    // --- label: small title inside the page ---
    Component {
        id: labelRow
        BarText {
            property var row
            property int rowIndex
            topPadding: Theme.spacing.md
            leftPadding: Theme.spacing.sm
            text: (row?.title ?? "").toUpperCase()
            font.pixelSize: Theme.font.size.small
            font.letterSpacing: 1
            color: Theme.colors.outline
        }
    }

    // --- note: a paragraph of explanation ---
    Component {
        id: noteRow
        BarText {
            property var row
            property int rowIndex
            text: row?.title ?? ""
            bold: false
            wrapMode: Text.Wrap
            color: Theme.colors.surfaceVariantText
        }
    }

    // --- audio: one device ---
    Component {
        id: audioRow
        PageRow {
            id: audio
            provider: root.provider
            body: audioBody
            readonly property var node: row?.node ?? null
            readonly property bool isSink: row?.kind === "sink"

            ColumnLayout {
                id: audioBody
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
                spacing: Theme.spacing.sm

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.sm

                    Icon {
                        name: audio.row?.isDefault ? "circle-check" : audio.isSink ? "speaker" : "mic"
                        size: 16
                        color: audio.row?.isDefault ? Theme.colors.primary : Theme.colors.surfaceVariantText
                    }
                    BarText {
                        Layout.fillWidth: true
                        text: Audio.nodeName(audio.node)
                        elide: Text.ElideRight
                    }
                    BarText {
                        visible: audio.row?.isDefault ?? false
                        text: I18n.t("em uso")
                        bold: false
                        font.pixelSize: Theme.font.size.small
                        color: Theme.colors.primary
                    }
                    PillButton {
                        visible: !(audio.row?.isDefault ?? true)
                        text: I18n.t("Usar")
                        onClicked: audio.isSink ? Audio.setDefaultSink(audio.node) : Audio.setDefaultSource(audio.node)
                    }
                }

                LevelControl {
                    value: audio.node?.audio?.volume ?? 0
                    muted: audio.node?.audio?.muted ?? false
                    icon: audio.isSink ? "volume-2" : "mic"
                    mutedIcon: audio.isSink ? "volume-x" : "mic-off"
                    onMoved: v => root.provider.setNodeVolume(audio.node, v)
                    onToggleMute: root.provider.toggleMute(audio.node)
                }
            }
        }
    }

    // --- brightness: one monitor ---
    Component {
        id: brightnessRow
        PageRow {
            id: bright
            provider: root.provider
            body: brightBody
            readonly property var monitor: Brightness.find(row?.connector ?? "")

            ColumnLayout {
                id: brightBody
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
                spacing: Theme.spacing.sm

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.sm

                    Icon { name: "monitor"; size: 16; color: Theme.colors.surfaceVariantText }
                    BarText { text: bright.row?.connector ?? "" }
                    BarText {
                        Layout.fillWidth: true
                        text: bright.row?.model ?? ""
                        bold: false
                        elide: Text.ElideRight
                        font.pixelSize: Theme.font.size.small
                        color: Theme.colors.surfaceVariantText
                    }
                    BarText {
                        visible: !(bright.monitor?.ready ?? false)
                        text: I18n.t("lendo…")
                        bold: false
                        font.pixelSize: Theme.font.size.small
                        color: Theme.colors.outline
                    }
                }

                LevelControl {
                    canMute: false
                    enabled: bright.monitor?.ready ?? false
                    value: bright.monitor ? bright.monitor.value / bright.monitor.max : 0
                    onMoved: v => Brightness.set(bright.row.connector, v * bright.monitor.max)
                }

                // Quick presets for this monitor
                RowLayout {
                    spacing: Theme.spacing.xs
                    Repeater {
                        model: [0, 25, 50, 75, 100]
                        PillButton {
                            required property int modelData
                            text: modelData + "%"
                            onClicked: Brightness.set(bright.row.connector, modelData * bright.monitor.max / 100)
                        }
                    }
                }
            }
        }
    }

    // --- temperature: night light color (warm ← → cold) ---
    Component {
        id: temperatureRow
        PageRow {
            id: temp
            provider: root.provider
            body: tempBody

            readonly property real range: NightLight.maxTemperature - NightLight.minTemperature

            ColumnLayout {
                id: tempBody
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
                spacing: Theme.spacing.sm

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.sm
                    Icon { name: "thermometer"; size: 16; color: Theme.colors.surfaceVariantText }
                    BarText { Layout.fillWidth: true; text: I18n.t("Temperatura") }
                    BarText {
                        text: I18n.t("quente ← → frio")
                        bold: false
                        font.pixelSize: Theme.font.size.small
                        color: Theme.colors.outline
                    }
                }

                LevelControl {
                    canMute: false
                    value: (NightLight.settings.temperature - NightLight.minTemperature) / temp.range
                    valueText: NightLight.settings.temperature + "K"
                    onMoved: v => NightLight.setTemperature(NightLight.minTemperature + v * temp.range)
                }
            }
        }
    }

    // --- time: start/end of the automatic schedule (− / + in 15 min steps) ---
    // --- input: a text field (a city, a date...) ---
    // row: { title, icon, value (shown / where editing starts), placeholder,
    //        hint (under it) }. ⏎ or a click edits it; there ⏎ hands the text to
    // provider.submitRow(row, text) (it returns "" when done, or what's wrong),
    // esc / ↑↓ leave it as it was. The launcher's search field gets the keys back.
    Component {
        id: inputRow
        PageRow {
            id: input
            provider: root.provider
            body: inputBody
            clickable: true
            onActivated: input.edit()

            property bool editing: false
            property string error: ""

            function edit() {
                root.provider.focusAt(rowIndex);
                error = "";
                field.text = row?.value ?? "";
                editing = true;
                field.forceActiveFocus();
                field.selectAll();
            }
            function finish() {
                stop();
                Launcher.focusSearch();
            }
            // Back to showing the row's value (edit() replaced that binding)
            function stop() {
                editing = false;
                field.text = Qt.binding(() => input.row?.value ?? "");
            }
            function submit() {
                const problem = root.provider.submitRow(row, field.text.trim());
                if (problem) error = problem;
                else finish();
            }

            ColumnLayout {
                id: inputBody
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
                spacing: Theme.spacing.sm

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.sm

                    Icon { name: input.row?.icon ?? ""; size: 16; color: Theme.colors.surfaceVariantText }
                    BarText { text: input.row?.title ?? "" }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: Theme.font.size.normal + 16
                        radius: Theme.radius.md
                        color: Qt.alpha(Theme.colors.surface, 0.85)
                        border.width: 1
                        border.color: input.editing ? Theme.colors.primary : Qt.alpha(Theme.colors.outline, 0.5)

                        TextInput {
                            id: field
                            anchors { fill: parent; leftMargin: Theme.spacing.md; rightMargin: Theme.spacing.md }
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true
                            color: Theme.colors.surfaceText
                            selectionColor: Qt.alpha(Theme.colors.primary, 0.4)
                            font.family: Theme.font.family
                            font.pixelSize: Theme.font.size.normal
                            selectByMouse: true
                            readOnly: !input.editing
                            // Not editing: shows the value (it follows the provider)
                            text: input.row?.value ?? ""
                            onTextEdited: input.error = ""

                            BarText {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: field.text === ""
                                text: input.row?.placeholder ?? ""
                                bold: false
                                color: Theme.colors.outline
                            }

                            // A click on the field edits it right away
                            MouseArea {
                                anchors.fill: parent
                                enabled: !input.editing
                                cursorShape: Qt.IBeamCursor
                                onClicked: input.edit()
                            }

                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) input.submit();
                                else if (event.key === Qt.Key_Escape || event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
                                    input.error = "";
                                    input.finish();
                                } else return;
                                event.accepted = true;
                            }
                            onActiveFocusChanged: if (!activeFocus && input.editing) input.stop()
                        }
                    }
                }

                BarText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: input.error || (input.row?.hint ?? "")
                    bold: false
                    wrapMode: Text.Wrap
                    font.pixelSize: Theme.font.size.small
                    color: input.error ? Theme.colors.error : Theme.colors.outline
                }
            }

            // ⏎ on this row (from the launcher)
            Connections {
                target: root.provider
                ignoreUnknownSignals: true
                function onInputRequested(key) { if (key === input.row?.key) input.edit(); }
            }
            // Leaving the page / closing the launcher stops editing
            Connections {
                target: Launcher
                function onInPageChanged() { if (!Launcher.inPage && input.editing) input.finish(); }
            }
        }
    }

    Component {
        id: timeRow
        PageRow {
            id: time
            provider: root.provider
            body: timeBody

            RowLayout {
                id: timeBody
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
                spacing: Theme.spacing.sm

                Icon { name: time.row?.icon ?? ""; size: 16; color: Theme.colors.surfaceVariantText }
                BarText { Layout.fillWidth: true; text: time.row?.title ?? "" }
                // ± go through the provider (adjustRow, like ←/→): the night light's
                // schedule, the automatic theme's hours...
                IconButton {
                    icon: "minus"
                    onClicked: root.provider.adjustRow(time.row, -1)
                }
                BarText {
                    Layout.preferredWidth: 48
                    horizontalAlignment: Text.AlignHCenter
                    text: time.row?.text ?? ""
                    font.pixelSize: Theme.font.size.large
                }
                IconButton {
                    icon: "plus"
                    onClicked: root.provider.adjustRow(time.row, 1)
                }
            }
        }
    }

    // ===== Configurações rows =====

    // --- choice: one option out of a few (segmented buttons) ---
    // row: { title, icon, kind, current, options: [{ value, label }] }
    Component {
        id: choiceRow
        PageRow {
            id: choice
            provider: root.provider
            body: choiceBody

            ColumnLayout {
                id: choiceBody
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
                spacing: Theme.spacing.sm

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.sm
                    Icon { name: choice.row?.icon ?? ""; size: 16; color: Theme.colors.surfaceVariantText }
                    BarText { Layout.fillWidth: true; text: choice.row?.title ?? "" }
                }

                // Wraps to more lines when there are many options (matugen styles)
                Flow {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.xs

                    Repeater {
                        model: choice.row?.options ?? []
                        PillButton {
                            required property var modelData
                            required property int index
                            readonly property bool selected: modelData.value === choice.row.current
                            // The option cursor (←/→; ⏎ applies it)
                            readonly property bool cursor: choice.focused && root.provider.focusOption === index
                            text: modelData.label
                            accent: selected ? Theme.colors.primary : Theme.colors.surfaceVariantText
                            border.width: cursor ? 2 : selected ? 1 : 0
                            border.color: cursor ? Theme.colors.surfaceText : Theme.colors.primary
                            onClicked: {
                                root.provider.focusAt(choice.rowIndex);
                                root.provider.focusOption = index;
                                root.provider.setChoice(choice.row.kind, modelData.value);
                            }
                        }
                    }
                }
            }
        }
    }

    // --- choice drawn as ONE line: title on the left, a drop-down on the right ---
    // row: { title, icon, kind, current, style: "select", options: [{ value, label, swatch? }] }
    // (swatch: colors shown as a ColorSwatch on the button and in the list)
    // ⏎ or a click opens the list (a PopupMenu, like
    // the tray's menus), where ↑/↓ ⏎ pick and esc closes.
    Component {
        id: selectRow
        PageRow {
            id: select
            provider: root.provider
            body: selectBody

            readonly property bool open: menu.visible
            readonly property var options: row?.options ?? []
            readonly property var currentOption: options.find(o => o.value === row?.current) ?? null

            function toggleMenu() {
                root.provider.focusAt(rowIndex);
                menu.toggle(options.map(o => ({
                    text: o.label,
                    value: o.value,
                    buttonType: QsMenuButtonType.RadioButton,
                    checked: o.value === row.current,
                    swatch: o.swatch
                })), selectButton);
            }

            function pick(value) {
                root.provider.focusAt(rowIndex);
                root.provider.setChoice(row.kind, value);
            }

            RowLayout {
                id: selectBody
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
                spacing: Theme.spacing.sm

                Icon { name: select.row?.icon ?? ""; size: 16; color: Theme.colors.surfaceVariantText }
                BarText { Layout.fillWidth: true; text: select.row?.title ?? ""; elide: Text.ElideRight }

                // The button: current value + ▾
                Rectangle {
                    id: selectButton
                    implicitWidth: Math.max(96, buttonContent.implicitWidth + Theme.spacing.md * 2)
                    implicitHeight: Theme.font.size.normal + 12
                    radius: Theme.radius.pill(height)
                    color: buttonMouse.containsMouse || select.open ? Qt.alpha(Theme.colors.primary, 0.25) : Qt.alpha(Theme.colors.primary, 0.12)
                    border.width: select.open ? 1 : 0
                    border.color: Theme.colors.primary
                    Behavior on color { ColorAnim { duration: Theme.anim.fast } }

                    RowLayout {
                        id: buttonContent
                        anchors { fill: parent; leftMargin: Theme.spacing.md; rightMargin: Theme.spacing.sm }
                        spacing: Theme.spacing.xs
                        ColorSwatch {
                            visible: select.currentOption?.swatch !== undefined
                            small: true
                            colors: select.currentOption?.swatch ?? null
                        }
                        BarText {
                            Layout.fillWidth: true
                            text: select.currentOption?.label ?? ""
                            color: Theme.colors.primary
                            font.pixelSize: Theme.font.size.normal
                        }
                        Icon { name: select.open ? "chevron-up" : "chevron-down"; size: 14; color: Theme.colors.primary }
                    }

                    MouseArea {
                        id: buttonMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: select.toggleMenu()
                    }
                }
            }

            // The list: the shell's menu (components/PopupMenu), the same as the
            // tray icons' menus. Its own window, so the page's scrolling area
            // can't cut it off; a click outside closes it.
            PopupMenu {
                id: menu
                onChosen: entry => select.pick(entry.value)
                // While open, the launcher hands it its keys (↑↓ ⏎ esc)
                onVisibleChanged: {
                    if (visible) Launcher.menu = menu;
                    else if (Launcher.menu === menu) Launcher.menu = null;
                }
            }
            // ⏎ on this row (from the launcher)
            Connections {
                target: root.provider
                ignoreUnknownSignals: true   // only PagedProviders have it
                function onSelectRequested(key) { if (key === select.row?.key) select.toggleMenu(); }
            }

            // Leaving the page / closing the launcher closes the list too
            Connections {
                target: Launcher
                function onInPageChanged() { if (!Launcher.inPage) menu.close(); }
                function onOpenChanged() { menu.close(); }
            }
        }
    }

    // --- choice drawn as big tiles (like the session menu's buttons) ---
    // row: { kind, current, style: "tiles", options: [{ value, label, icon }] }
    Component {
        id: tilesRow
        PageRow {
            id: tiles
            provider: root.provider
            body: tilesBody

            RowLayout {
                id: tilesBody
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
                spacing: Theme.spacing.md

                Repeater {
                    model: tiles.row?.options ?? []

                    Rectangle {
                        id: tile
                        required property var modelData
                        required property int index
                        readonly property bool selected: modelData.value === tiles.row.current
                        // The option cursor (←/→; ⏎ applies it)
                        readonly property bool cursor: tiles.focused && root.provider.focusOption === index

                        Layout.fillWidth: true
                        implicitHeight: 96
                        radius: Theme.radius.md
                        color: selected ? Qt.alpha(Theme.colors.primary, 0.18)
                             : tileMouse.containsMouse ? Theme.colors.surfaceVariant
                             : Qt.alpha(Theme.colors.surfaceVariant, 0.5)
                        border.width: cursor ? 2 : selected ? 1 : 0
                        border.color: cursor ? Theme.colors.surfaceText : Qt.alpha(Theme.colors.primary, 0.6)
                        Behavior on color { ColorAnim {} }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: Theme.spacing.md

                            Icon {
                                Layout.alignment: Qt.AlignHCenter
                                name: tile.modelData.icon ?? ""
                                size: 32
                                color: tile.selected ? Theme.colors.primary : Theme.colors.surfaceVariantText
                            }
                            BarText {
                                Layout.alignment: Qt.AlignHCenter
                                text: tile.modelData.label
                                color: tile.selected ? Theme.colors.primary : Theme.colors.surfaceText
                            }
                        }

                        MouseArea {
                            id: tileMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.provider.focusAt(tiles.rowIndex);
                                root.provider.focusOption = tile.index;
                                root.provider.setChoice(tiles.row.kind, tile.modelData.value);
                            }
                        }
                    }
                }
            }
        }
    }

    // --- palette: name + color swatches, read from its JSON file ---
    Component {
        id: paletteRow
        PageRow {
            id: pal
            provider: root.provider
            body: palBody
            clickable: true
            onActivated: root.provider.useRow(pal.row, false)

            // The palette's colors in the current mode (dark/light)
            property var colors: ({})
            FileView {
                // (no name yet while the row is being created: read nothing)
                path: pal.row?.name ? Quickshell.shellPath(`theme/palettes/${pal.row.name}.json`) : ""
                onLoaded: {
                    try {
                        pal.colors = JSON.parse(text())[ColorScheme.settings.mode] ?? {};
                    } catch (e) {
                        pal.colors = {};
                    }
                }
            }

            RowLayout {
                id: palBody
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
                spacing: Theme.spacing.md

                // Swatches: background with the 3 accent colors on it
                ColorSwatch {
                    colors: pal.colors.mSurface ? {
                        surface: pal.colors.mSurface, primary: pal.colors.mPrimary,
                        secondary: pal.colors.mSecondary, tertiary: pal.colors.mTertiary
                    } : null
                }

                BarText {
                    Layout.fillWidth: true
                    text: pal.row?.name ?? ""
                    elide: Text.ElideRight
                }
                Icon {
                    visible: pal.row?.active ?? false
                    name: "circle-check"
                    size: 16
                    color: Theme.colors.primary
                }
            }
        }
    }

    // --- wallpaper: thumbnail + name ---
    Component {
        id: wallpaperRow
        PageRow {
            id: wall
            provider: root.provider
            body: wallBody
            clickable: true
            onActivated: root.provider.useRow(wall.row, false)

            RowLayout {
                id: wallBody
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
                spacing: Theme.spacing.md

                Rectangle {
                    implicitWidth: 96
                    implicitHeight: 54
                    radius: Theme.radius.sm
                    color: Theme.colors.surfaceVariant
                    clip: true

                    Image {
                        anchors.fill: parent
                        source: wall.row ? "file://" + wall.row.path : ""
                        // Decode small (a 5K image would otherwise take ~60MB each)
                        sourceSize: Qt.size(192, 108)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }

                BarText {
                    Layout.fillWidth: true
                    text: wall.row?.name ?? ""
                    elide: Text.ElideRight
                }
                Icon {
                    visible: wall.row?.active ?? false
                    name: "circle-check"
                    size: 16
                    color: Theme.colors.primary
                }
            }
        }
    }

    // --- fontsize: text size slider + presets ---
    Component {
        id: fontSizeRow
        PageRow {
            id: sizeItem
            provider: root.provider
            body: sizeBody

            ColumnLayout {
                id: sizeBody
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
                spacing: Theme.spacing.sm

                LevelControl {
                    canMute: false
                    value: (Preferences.fontSize - Preferences.minFontSize) / (Preferences.maxFontSize - Preferences.minFontSize)
                    valueText: I18n.t("%1 px", Preferences.fontSize)
                    onMoved: v => Preferences.setFontSize(Preferences.minFontSize + v * (Preferences.maxFontSize - Preferences.minFontSize))
                }

                RowLayout {
                    spacing: Theme.spacing.xs
                    Repeater {
                        model: [
                            { px: 11, label: I18n.t("Pequeno") },
                            { px: 12, label: I18n.t("Padrão") },
                            { px: 14, label: I18n.t("Grande") }
                        ]
                        PillButton {
                            required property var modelData
                            text: modelData.label
                            accent: Preferences.fontSize === modelData.px ? Theme.colors.primary : Theme.colors.surfaceVariantText
                            onClicked: Preferences.setFontSize(modelData.px)
                        }
                    }
                }
            }
        }
    }

    // --- font: its name written in it ---
    // row: { name, active, isDefault }
    Component {
        id: fontRow
        PageRow {
            id: fontItem
            provider: root.provider
            body: fontBody
            clickable: true
            onActivated: root.provider.useRow(fontItem.row, false)

            RowLayout {
                id: fontBody
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
                spacing: Theme.spacing.md

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        text: fontItem.row?.name ?? ""
                        font.family: fontItem.row?.name ?? ""
                        font.pixelSize: Theme.font.size.large
                        color: Theme.colors.surfaceText
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "Aa Bb Cc 0123 · ção"
                        font.family: fontItem.row?.name ?? ""
                        font.pixelSize: Theme.font.size.small
                        color: Theme.colors.surfaceVariantText
                        elide: Text.ElideRight
                    }
                }
                BarText {
                    visible: fontItem.row?.isDefault ?? false
                    text: I18n.t("padrão")
                    bold: false
                    font.pixelSize: Theme.font.size.small
                    color: Theme.colors.outline
                }
                Icon {
                    visible: fontItem.row?.active ?? false
                    name: "circle-check"
                    size: 16
                    color: Theme.colors.primary
                }
            }
        }
    }

    // --- radius: rounded corners slider + presets ---
    Component {
        id: radiusRow
        PageRow {
            id: corners
            provider: root.provider
            body: cornersBody

            ColumnLayout {
                id: cornersBody
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
                spacing: Theme.spacing.sm

                // Icon + title, like the choices' (when the row brings a title)
                RowLayout {
                    Layout.fillWidth: true
                    visible: (corners.row?.title ?? "") !== ""
                    spacing: Theme.spacing.sm
                    Icon { name: corners.row?.icon ?? ""; size: 16; color: Theme.colors.surfaceVariantText }
                    BarText { Layout.fillWidth: true; text: corners.row?.title ?? ""; elide: Text.ElideRight }
                }

                LevelControl {
                    canMute: false
                    value: Preferences.radius / Preferences.maxRadius
                    valueText: I18n.t("%1 px", Preferences.radius)
                    onMoved: v => Preferences.setRadius(v * Preferences.maxRadius)
                }

                RowLayout {
                    spacing: Theme.spacing.xs
                    Repeater {
                        model: [
                            { px: 0, label: I18n.t("Reto") },
                            { px: 12, label: I18n.t("Padrão") },
                            { px: 20, label: I18n.t("Bem redondo") }
                        ]
                        PillButton {
                            required property var modelData
                            text: modelData.label
                            onClicked: Preferences.setRadius(modelData.px)
                        }
                    }
                }

                // A sample of every corner size, so the effect shows right here
                RowLayout {
                    Layout.topMargin: Theme.spacing.sm
                    spacing: Theme.spacing.md
                    Repeater {
                        model: [Theme.radius.sm, Theme.radius.md, Theme.radius.lg]
                        Rectangle {
                            required property int modelData
                            implicitWidth: 48
                            implicitHeight: 32
                            radius: modelData
                            color: Theme.colors.surfaceVariant
                            border.width: 1
                            border.color: Qt.alpha(Theme.colors.primary, 0.5)
                        }
                    }
                    Rectangle {
                        implicitWidth: 64
                        implicitHeight: 24
                        radius: Theme.radius.pill(height)
                        color: Qt.alpha(Theme.colors.primary, 0.2)
                        border.width: 1
                        border.color: Theme.colors.primary
                    }
                }
            }
        }
    }

    // --- opacity: transparency of the bar and panels ---
    // The slider shows TRANSPARENCY (0% = solid → 70%), which reads more
    // naturally than opacity; Preferences stores the opacity (1 → 0.3).
    Component {
        id: opacityRow
        PageRow {
            id: see
            provider: root.provider
            body: seeBody

            readonly property real maxTransparency: 1 - Preferences.minOpacity
            readonly property real transparency: 1 - Preferences.opacity

            ColumnLayout {
                id: seeBody
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
                spacing: Theme.spacing.sm

                // Icon + title, like the choices' (when the row brings a title)
                RowLayout {
                    Layout.fillWidth: true
                    visible: (see.row?.title ?? "") !== ""
                    spacing: Theme.spacing.sm
                    Icon { name: see.row?.icon ?? ""; size: 16; color: Theme.colors.surfaceVariantText }
                    BarText { Layout.fillWidth: true; text: see.row?.title ?? ""; elide: Text.ElideRight }
                }

                LevelControl {
                    canMute: false
                    value: see.transparency / see.maxTransparency
                    valueText: Math.round(see.transparency * 100) + "%"
                    onMoved: v => Preferences.setOpacity(1 - v * see.maxTransparency)
                }

                RowLayout {
                    spacing: Theme.spacing.xs
                    Repeater {
                        model: [
                            { opacity: 1, label: I18n.t("Sólido") },
                            { opacity: 0.85, label: "15%" },
                            { opacity: 0.7, label: "30%" },
                            { opacity: 0.5, label: "50%" }
                        ]
                        PillButton {
                            required property var modelData
                            text: modelData.label
                            onClicked: Preferences.setOpacity(modelData.opacity)
                        }
                    }
                }

                BarText {
                    Layout.fillWidth: true
                    text: I18n.t("Vale para a barra, o launcher, o menu de sessão, o OSD e as notificações. Textos e ícones continuam sólidos.")
                    bold: false
                    wrapMode: Text.Wrap
                    font.pixelSize: Theme.font.size.small
                    color: Theme.colors.outline
                }
            }
        }
    }

    // --- action: network connection, Wi-Fi network, Bluetooth device... ---
    Component {
        id: actionRow
        PageRow {
            id: action
            provider: root.provider
            body: actionBody
            clickable: true
            // Clicking the row (not the trash button) = ⏎
            onActivated: {
                if (!root.provider.useRow(action.row, false)) Launcher.close();
            }
            readonly property bool canForget: (row?.kind === "wifi" && row.network.known)
                || (row?.kind === "bt" && row.device.paired)

            ColumnLayout {
                id: actionBody
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
                spacing: Theme.spacing.sm

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.md

                    Icon {
                        name: action.row?.icon ?? ""
                        size: 20
                        color: Theme.colors.primary
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        BarText {
                            Layout.fillWidth: true
                            text: action.row?.title ?? ""
                            elide: Text.ElideRight
                        }
                        BarText {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: action.row?.subtitle ?? ""
                            bold: false
                            elide: Text.ElideRight
                            font.pixelSize: Theme.font.size.small
                            color: Theme.colors.surfaceVariantText
                        }
                    }
                    // What ⏎ does, only on the focused row
                    BarText {
                        visible: action.focused && text !== ""
                        text: action.row?.hint ?? ""
                        bold: false
                        font.pixelSize: Theme.font.size.small
                        color: Theme.colors.outline
                    }
                    IconButton {
                        visible: action.canForget
                        icon: "trash-2"
                        iconColor: Theme.colors.error
                        onClicked: root.provider.forgetRow(action.row)
                    }
                }
            }
        }
    }

    // --- meters: download / upload / graph / details ---
    Component {
        id: metersRow
        ColumnLayout {
            property var row
            property int rowIndex
            spacing: Theme.spacing.md

            // Like Noctalia's bar: arrow + speed
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.xl

                Repeater {
                    model: [
                        { icon: "arrow-down", label: I18n.t("Download"), rate: Network.downRate, color: Theme.colors.primary },
                        { icon: "arrow-up", label: I18n.t("Upload"), rate: Network.upRate, color: Theme.colors.tertiary }
                    ]
                    RowLayout {
                        required property var modelData
                        spacing: Theme.spacing.sm
                        Icon { name: modelData.icon; size: 22; color: modelData.color }
                        ColumnLayout {
                            spacing: 0
                            BarText {
                                text: modelData.label
                                bold: false
                                font.pixelSize: Theme.font.size.small
                                color: Theme.colors.surfaceVariantText
                            }
                            BarText {
                                text: Network.formatRate(modelData.rate)
                                font.pixelSize: Theme.font.size.large
                            }
                        }
                    }
                }
            }

            // Last 60 seconds: download filled, upload as a line
            Canvas {
                id: graph
                Layout.fillWidth: true
                implicitHeight: 80

                readonly property var history: Network.history
                readonly property color downColor: Theme.colors.primary
                readonly property color upColor: Theme.colors.tertiary
                onHistoryChanged: requestPaint()
                onDownColorChanged: requestPaint()
                onWidthChanged: requestPaint()

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    const data = history;
                    const n = Network.historyLength;
                    if (data.length < 2) return;

                    // Scale: the biggest value on screen (at least 10 kB/s, so a
                    // quiet network doesn't look like a storm)
                    const peak = Math.max(10000, ...data.map(d => Math.max(d.down, d.up)));
                    const x = i => (n - data.length + i) * width / (n - 1);
                    const y = v => height - 2 - (v / peak) * (height - 4);

                    ctx.beginPath();
                    ctx.moveTo(x(0), height);
                    data.forEach((d, i) => ctx.lineTo(x(i), y(d.down)));
                    ctx.lineTo(x(data.length - 1), height);
                    ctx.closePath();
                    ctx.fillStyle = Qt.alpha(downColor, 0.25);
                    ctx.fill();

                    ctx.lineWidth = 1.5;
                    ctx.strokeStyle = downColor;
                    ctx.beginPath();
                    data.forEach((d, i) => i === 0 ? ctx.moveTo(x(i), y(d.down)) : ctx.lineTo(x(i), y(d.down)));
                    ctx.stroke();

                    ctx.strokeStyle = upColor;
                    ctx.beginPath();
                    data.forEach((d, i) => i === 0 ? ctx.moveTo(x(i), y(d.up)) : ctx.lineTo(x(i), y(d.up)));
                    ctx.stroke();
                }

                Rectangle {
                    anchors.fill: parent
                    color: "transparent"
                    radius: Theme.radius.sm
                    border.width: 1
                    border.color: Qt.alpha(Theme.colors.outline, 0.3)
                }
            }

            // Details
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Theme.spacing.md
                rowSpacing: Theme.spacing.xs

                Repeater {
                    model: [
                        [I18n.t("Interface"), Network.interfaceName],
                        [I18n.t("Endereço IP"), Network.ipAddress],
                        [I18n.t("Velocidade do link"), Network.isWired && Network.device?.linkSpeed > 0 ? `${Network.device.linkSpeed} Mb/s` : ""],
                        [I18n.t("Internet"), !Network.connected ? I18n.t("sem conexão") : Network.limited ? I18n.t("limitada") : I18n.t("ok")]
                    ].filter(pair => pair[1] !== "")
                     .reduce((all, pair) => all.concat(pair), [])   // [[a, b], [c, d]] → [a, b, c, d] (no .flat() in QML's JS)

                    BarText {
                        required property string modelData
                        required property int index
                        Layout.fillWidth: index % 2 === 0
                        horizontalAlignment: index % 2 === 0 ? Text.AlignLeft : Text.AlignRight
                        text: modelData
                        bold: index % 2 === 1
                        font.pixelSize: Theme.font.size.small
                        color: index % 2 === 0 ? Theme.colors.surfaceVariantText : Theme.colors.surfaceText
                    }
                }
            }
        }
    }
}
