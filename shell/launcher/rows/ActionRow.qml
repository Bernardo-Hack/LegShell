import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher

PageRow {
    id: action
    body: actionBody
    clickable: true
    onActivated: {
        if (!action.provider.useRow(action.row, false)) Launcher.close();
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
                color: action.row?.muted ? Theme.colors.surfaceVariantText : Theme.colors.primary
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
                ToggleSwitch {
                    visible: action.row?.toggle !== undefined
                    Layout.topMargin: Theme.spacing.sm
                    checked: action.row?.toggle === true
                    onToggled: {
                        action.provider.focusAt(action.rowIndex);
                        action.provider.useRow(action.row, false);
                    }
                }
            }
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
                onClicked: action.provider.forgetRow(action.row)
            }
        }
    }
}
