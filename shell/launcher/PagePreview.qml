import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher.rows

ColumnLayout {
    id: root

    property var entry

    readonly property var provider: entry?.provider ?? null
    readonly property string kind: entry?.kind ?? ""
    Binding { target: root.provider; property: "pageKind"; value: root.kind; when: root.provider !== null }

    onKindChanged: provider?.resetFocus(kind)
    Component.onCompleted: provider?.resetFocus(kind)

    spacing: Theme.spacing.md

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
            text: root.entry?.title ?? ""
            font.pixelSize: Theme.font.size.large
        }
        BarText {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            text: root.provider?.pageNote(root.kind) ?? ""
            visible: text !== ""
            bold: false
            elide: Text.ElideRight
            font.pixelSize: Theme.font.size.small
            color: Theme.colors.surfaceVariantText
        }
        Item {
            Layout.fillWidth: true
        }
    }

    Flickable {
        id: flick
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: column.implicitHeight
        contentHeight: column.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Flow {
            id: column
            width: flick.width
            spacing: Theme.spacing.xs

            Repeater {
                id: repeater

                model: ScriptModel {
                    values: root.provider ? root.provider.rowsOf(root.kind) : []
                    objectProp: "key"
                }

                delegate: Loader {
                    id: rowLoader

                    required property var modelData
                    required property int index

                    width: modelData.third ? Math.floor((column.width - column.spacing * 2) / 3)
                        : modelData.half ? Math.floor((column.width - column.spacing) / 2) : column.width
                    sourceComponent: modelData.type === "choice" && modelData.style === "tiles" ? tilesRow
                        : root.provider?.isSelect(modelData) ? selectRow : ({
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
                        markdown: markdownRow,
                        meters: metersRow,
                        audio: audioRow,
                        brightness: brightnessRow,
                        action: actionRow,
                        section: sectionRow,
                        barorder: barOrderRow
                    })[modelData.type] ?? null

                    Binding { target: rowLoader.item; property: "provider"; value: root.provider; when: rowLoader.item !== null && rowLoader.item.provider !== undefined }
                    Binding { target: rowLoader.item; property: "row"; value: rowLoader.modelData; when: rowLoader.item !== null }
                    Binding { target: rowLoader.item; property: "rowIndex"; value: rowLoader.index; when: rowLoader.item !== null }
                }
            }
        }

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

    Component { id: labelRow; LabelRow {} }
    Component { id: noteRow; NoteRow {} }
    Component { id: markdownRow; MarkdownRow {} }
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
    Component { id: sectionRow; SectionRow {} }
}
