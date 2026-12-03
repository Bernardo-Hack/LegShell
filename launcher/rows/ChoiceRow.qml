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

// --- choice: one option out of a few (segmented buttons) ---
// row: { title, icon, kind, current, options: [{ value, label }] }
// On/off pills instead (several can be on): no "current", each option has
// "on" (⏎ / a click calls setChoice with its value: the provider flips it)
PageRow {
    id: choice
    body: choiceBody

    ColumnLayout {
        id: choiceBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.sm

        RowHeader { row: choice.row }

        // Wraps to more lines when there are many options (matugen styles)
        Flow {
            Layout.fillWidth: true
            spacing: Theme.spacing.xs

            Repeater {
                model: choice.row?.options ?? []
                PillButton {
                    required property var modelData
                    required property int index
                    readonly property bool selected: modelData.on ?? modelData.value === choice.row.current
                    // The option cursor (←/→; ⏎ applies it)
                    readonly property bool cursor: choice.focused && choice.provider.focusOption === index
                    text: modelData.label
                    accent: selected ? Theme.colors.primary : Theme.colors.surfaceVariantText
                    border.width: cursor ? 2 : selected ? 1 : 0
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
