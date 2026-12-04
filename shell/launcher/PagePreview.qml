import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher.rows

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
                    // One type per row type (launcher/rows/). "choice" rows with style
                    // "tiles" are drawn as big buttons, with style "select" as one line
                    // with a drop-down list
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
                        action: actionRow,
                        barorder: barOrderRow
                    })[modelData.type] ?? null

                    // Hand the row data (and the provider) to the loaded row
                    Binding { target: rowLoader.item; property: "provider"; value: root.provider; when: rowLoader.item !== null && rowLoader.item.provider !== undefined }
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

    // ===== Row types (each in launcher/rows/) =====
    Component { id: labelRow; LabelRow {} }
    Component { id: noteRow; NoteRow {} }
    Component { id: choiceRow; ChoiceRow {} }
    Component { id: selectRow; SelectRow {} }
    Component { id: tilesRow; TilesRow {} }
    Component { id: barOrderRow; BarOrderRow {} }
    Component { id: paletteRow; PaletteRow {} }
    Component { id: wallpaperRow; WallpaperRow {} }
    Component { id: fontRow; FontRow {} }
    Component { id: fontSizeRow; FontSizeRow {} }
    Component { id: radiusRow; RadiusRow {} }
    Component { id: opacityRow; OpacityRow {} }
    Component { id: temperatureRow; TemperatureRow {} }
    Component { id: timeRow; TimeRow {} }
    Component { id: inputRow; InputRow {} }
    Component { id: metersRow; MetersRow {} }
    Component { id: audioRow; AudioRow {} }
    Component { id: brightnessRow; BrightnessRow {} }
    Component { id: actionRow; ActionRow {} }
}
