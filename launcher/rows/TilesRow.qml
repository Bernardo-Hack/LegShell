import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher

// --- choice drawn as big tiles (like the session menu's buttons) ---
// row: { kind, current, style: "tiles", options: [{ value, label, icon }] }
PageRow {
    id: tiles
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
                readonly property bool cursor: tiles.focused && tiles.provider.focusOption === index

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
                        tiles.provider.focusAt(tiles.rowIndex);
                        tiles.provider.focusOption = tile.index;
                        tiles.provider.setChoice(tiles.row.kind, tile.modelData.value);
                    }
                }
            }
        }
    }
}
