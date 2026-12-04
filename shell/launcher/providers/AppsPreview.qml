import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components

// App preview: large icon, name and description.
ColumnLayout {
    property var entry // selected item (comes from the launcher)

    readonly property var app: entry?.app ?? null

    spacing: Theme.spacing.md

    Item { Layout.fillHeight: true } // centers vertically

    IconImage {
        Layout.alignment: Qt.AlignHCenter
        visible: (entry?.iconSource ?? "") !== ""
        source: entry?.iconSource ?? ""
        implicitSize: 72
        // never squeezed by the layout (see the icon in panels/AppLauncher.qml)
        Layout.minimumWidth: 72
        Layout.minimumHeight: 72
    }

    BarText {
        Layout.alignment: Qt.AlignHCenter
        Layout.maximumWidth: parent.width
        text: app?.name ?? ""
        font.pixelSize: Theme.font.size.large + 2
        elide: Text.ElideRight
    }

    BarText {
        Layout.fillWidth: true
        visible: text !== ""
        text: app?.comment || app?.genericName || ""
        bold: false
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        color: Theme.colors.surfaceVariantText
    }

    BarText {
        Layout.fillWidth: true
        visible: text !== ""
        text: (app?.categories ?? []).filter(c => !c.startsWith("X-")).join(" · ")
        bold: false
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: Theme.font.size.small
        color: Theme.colors.outline
    }

    Item { Layout.fillHeight: true }
}
