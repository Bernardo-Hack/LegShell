import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services
import qs.launcher

PageRow {
    id: section
    body: sectionBody
    clickable: true
    color: focused ? Theme.colors.surfaceVariant : Qt.alpha(Theme.colors.surfaceVariant, 0.5)
    onActivated: section.provider.useRow(section.row, false)

    RowLayout {
        id: sectionBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.md

        Icon {
            name: "chevron-right"
            size: 14
            color: Theme.colors.surfaceVariantText
            rotation: section.row?.open ? 90 : 0
            Behavior on rotation { Anim { duration: Theme.anim.fast } }
        }
        Icon {
            name: section.row?.icon ?? ""
            size: 18
            color: Theme.colors.primary
        }
        BarText {
            Layout.fillWidth: true
            Layout.maximumWidth: Math.ceil(implicitWidth)
            Layout.horizontalStretchFactor: 1000
            text: section.row?.title ?? ""
            elide: Text.ElideMiddle
        }
        BarText {
            Layout.fillWidth: true
            Layout.horizontalStretchFactor: 1
            horizontalAlignment: Text.AlignRight
            text: section.row?.subtitle ?? ""
            bold: false
            elide: Text.ElideRight
            font.pixelSize: Theme.font.size.small
            color: Theme.colors.outline
        }

        Rectangle {
            id: trash
            visible: !!section.row?.trash
            implicitWidth: trashContent.implicitWidth + Theme.spacing.sm * 2
            implicitHeight: trashContent.implicitHeight + 4
            radius: Theme.radius.sm
            color: trashMouse.containsMouse ? Qt.alpha(Theme.colors.error, 0.15) : "transparent"
            Behavior on color { ColorAnim { duration: Theme.anim.fast } }

            RowLayout {
                id: trashContent
                anchors.centerIn: parent
                spacing: Theme.spacing.xs
                Icon {
                    name: "trash-2"
                    size: 14
                    color: trashMouse.containsMouse ? Theme.colors.error : Theme.colors.surfaceVariantText
                }
                BarText {
                    text: section.row?.trash?.label ?? ""
                    bold: false
                    font.pixelSize: Theme.font.size.small
                    color: trashMouse.containsMouse ? Theme.colors.error : Theme.colors.surfaceVariantText
                }
            }

            MouseArea {
                id: trashMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onContainsMouseChanged: {
                    if (containsMouse) Tooltip.show(trash, section.row?.trash?.tip ?? "");
                    else Tooltip.hide(trash);
                }
                onClicked: {
                    Tooltip.hide(trash);
                    section.provider.forgetRow(section.row);
                }
            }
            Component.onDestruction: Tooltip.hide(trash)
        }
    }
}
