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

// --- audio: one device ---
PageRow {
    id: audio
    body: audioBody
    readonly property var node: row?.node ?? null
    readonly property bool isSink: row?.kind === "sink"

    ColumnLayout {
        id: audioBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.sm

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm

            Icon {
                name: audio.row?.isDefault ? "circle-check" : audio.isSink ? "speaker" : "mic"
                size: 16
                color: audio.row?.isDefault ? Theme.colors.primary : Theme.colors.surfaceVariantText
            }
            BarText {
                Layout.fillWidth: true
                text: Audio.nodeName(audio.node)
                elide: Text.ElideRight
            }
            BarText {
                visible: audio.row?.isDefault ?? false
                text: I18n.t("em uso")
                bold: false
                font.pixelSize: Theme.font.size.small
                color: Theme.colors.primary
            }
            PillButton {
                visible: !(audio.row?.isDefault ?? true)
                text: I18n.t("Usar")
                onClicked: audio.isSink ? Audio.setDefaultSink(audio.node) : Audio.setDefaultSource(audio.node)
            }
        }

        LevelControl {
            value: audio.node?.audio?.volume ?? 0
            muted: audio.node?.audio?.muted ?? false
            icon: audio.isSink ? "volume-2" : "mic"
            mutedIcon: audio.isSink ? "volume-x" : "mic-off"
            onMoved: v => audio.provider.setNodeVolume(audio.node, v)
            onToggleMute: audio.provider.toggleMute(audio.node)
        }
    }
}
