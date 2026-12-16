import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.launcher

PageRow {
    id: select
    body: selectBody

    readonly property var options: row?.options ?? []
    readonly property var currentOption: options.find(o => o.value === row?.current) ?? null

    function toggleMenu() {
        select.provider.focusAt(rowIndex);
        button.toggle();
    }

    function pick(value) {
        select.provider.focusAt(rowIndex);
        select.provider.setChoice(row.kind, value);
    }

    ColumnLayout {
        id: selectBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.sm

        RowHeader { row: select.row }

        DropdownButton {
            id: button
            Layout.maximumWidth: selectBody.width
            minWidth: 96
            text: select.currentOption?.label ?? ""
            swatch: select.currentOption?.swatch
            entries: select.options.map(o => ({
                text: o.label,
                value: o.value,
                buttonType: QsMenuButtonType.RadioButton,
                checked: o.value === select.row?.current,
                swatch: o.swatch
            }))
            onClicked: select.toggleMenu()
            onChosen: value => select.pick(value)
        }
    }

    Connections {
        target: select.provider
        ignoreUnknownSignals: true
        function onSelectRequested(key) { if (key === select.row?.key) select.toggleMenu(); }
    }
}
