import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

RowLayout {
    id: header

    property var row: null

    Layout.fillWidth: true
    visible: (row?.title ?? "") !== ""
    spacing: Theme.spacing.sm

    Icon { name: header.row?.icon ?? ""; size: 16; color: Theme.colors.surfaceVariantText }
    BarText {
        Layout.fillWidth: true
        Layout.maximumWidth: Math.ceil(implicitWidth)
        Layout.horizontalStretchFactor: 1000
        text: header.row?.title ?? ""
        elide: Text.ElideRight
    }
    Icon {
        id: info
        visible: (header.row?.info ?? "") !== ""
        name: "info"
        size: 14
        color: infoHover.hovered ? Theme.colors.surfaceText : Theme.colors.outline

        HoverHandler {
            id: infoHover
            cursorShape: Qt.WhatsThisCursor
            onHoveredChanged: {
                if (hovered) Tooltip.show(info, header.row?.info ?? "");
                else Tooltip.hide(info);
            }
        }
        Component.onDestruction: Tooltip.hide(info)
    }
    Item { Layout.fillWidth: true; Layout.horizontalStretchFactor: 1 }
}
