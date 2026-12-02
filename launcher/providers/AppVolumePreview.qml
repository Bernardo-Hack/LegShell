import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services

// An app's volume (AppVolumeProvider): its icon, name and what it's playing,
// a big slider with the percentage, and mute.
ColumnLayout {
    id: root

    property var entry // selected item (comes from the launcher)

    readonly property var node: entry?.node ?? null
    readonly property bool muted: node?.audio?.muted ?? false
    readonly property real volume: node?.audio?.volume ?? 0

    spacing: Theme.spacing.md

    Item { Layout.fillHeight: true } // centers vertically

    // The app's icon (or a speaker)
    Item {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 72
        implicitHeight: 72
        Layout.minimumWidth: 72
        Layout.minimumHeight: 72

        IconImage {
            anchors.fill: parent
            visible: (root.entry?.iconSource ?? "") !== ""
            source: root.entry?.iconSource ?? ""
        }
        Icon {
            anchors.centerIn: parent
            visible: (root.entry?.iconSource ?? "") === ""
            name: "audio-lines"
            size: 56
            color: Theme.colors.primary
        }
    }

    BarText {
        Layout.alignment: Qt.AlignHCenter
        Layout.maximumWidth: root.width
        text: root.entry?.title ?? ""
        font.pixelSize: Theme.font.size.large + 2
        elide: Text.ElideRight
    }
    BarText {
        Layout.fillWidth: true
        visible: text !== ""
        text: root.node ? Audio.appMedia(root.node) : ""
        bold: false
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
        color: Theme.colors.surfaceVariantText
    }

    // Mute + slider + %
    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: Theme.spacing.lg
        Layout.leftMargin: Theme.spacing.xl
        Layout.rightMargin: Theme.spacing.xl
        spacing: Theme.spacing.md

        IconButton {
            icon: root.muted ? "volume-x" : "volume-2"
            iconColor: root.muted ? Theme.colors.error : Theme.colors.surfaceText
            onClicked: Audio.toggleNodeMute(root.node)
        }
        Slider {
            Layout.fillWidth: true
            value: root.volume
            muted: root.muted
            onMoved: v => Audio.setNodeVolume(root.node, v)
        }
        BarText {
            Layout.preferredWidth: 48
            horizontalAlignment: Text.AlignRight
            text: root.muted ? I18n.t("mudo") : Math.round(root.volume * 100) + "%"
            color: root.muted ? Theme.colors.outline : Theme.colors.surfaceText
        }
    }

    BarText {
        Layout.fillWidth: true
        text: I18n.t("Por cima do volume da saída: 100% = o volume do sistema")
        bold: false
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        font.pixelSize: Theme.font.size.small
        color: Theme.colors.outline
    }

    Item { Layout.fillHeight: true }
}
