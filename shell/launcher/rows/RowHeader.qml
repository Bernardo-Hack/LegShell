import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components

RowLayout {
    property var row: null

    Layout.fillWidth: true
    visible: (row?.title ?? "") !== ""
    spacing: Theme.spacing.sm

    Icon { name: row?.icon ?? ""; size: 16; color: Theme.colors.surfaceVariantText }
    BarText { Layout.fillWidth: true; text: row?.title ?? ""; elide: Text.ElideRight }
}
