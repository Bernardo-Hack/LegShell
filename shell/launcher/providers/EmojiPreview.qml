import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components

ColumnLayout {
    property var entry

    readonly property var emoji: entry?.emoji ?? null

    spacing: Theme.spacing.md

    Item { Layout.fillHeight: true }

    Text {
        Layout.alignment: Qt.AlignHCenter
        text: emoji?.emoji ?? ""
        font.family: "Noto Color Emoji"
        font.pixelSize: 96
    }

    BarText {
        Layout.fillWidth: true
        text: entry?.title ?? ""
        font.pixelSize: Theme.font.size.large + 2
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
    }

    BarText {
        Layout.fillWidth: true
        text: entry?.subtitle ?? ""
        bold: false
        horizontalAlignment: Text.AlignHCenter
        color: Theme.colors.surfaceVariantText
    }

    BarText {
        Layout.fillWidth: true
        visible: text !== ""
        text: (entry?.keywords ?? []).join(" · ")
        bold: false
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: Theme.font.size.small
        color: Theme.colors.outline
    }

    Item { Layout.fillHeight: true }
}
