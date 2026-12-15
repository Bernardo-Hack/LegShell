import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher
import qs.launcher.rows

PageRow {
    id: choice
    body: choiceBody

    ColumnLayout {
        id: choiceBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.sm

        RowHeader { row: choice.row }

        Flow {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm

            Repeater {
                model: choice.row?.options ?? []
                PillButton {
                    required property var modelData
                    required property int index
                    readonly property bool selected: modelData.value === choice.row.current
                    readonly property bool cursor: choice.focused && choice.provider.focusOption === index
                    text: modelData.label
                    accent: selected ? Theme.colors.primary : Theme.colors.surfaceVariantText
                    border.width: cursor ? 2 : selected && !filled ? 1 : 0
                    border.color: cursor ? Theme.colors.surfaceText : Theme.colors.primary
                    onClicked: {
                        choice.provider.focusAt(choice.rowIndex);
                        choice.provider.focusOption = index;
                        choice.provider.setChoice(choice.row.kind, modelData.value);
                    }
                }
            }
        }
    }
}
