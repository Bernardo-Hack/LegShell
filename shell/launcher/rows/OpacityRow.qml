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

// --- opacity: transparency of the bar and panels ---
// The slider shows TRANSPARENCY (0% = solid → 70%), which reads more
// naturally than opacity; Preferences stores the opacity (1 → 0.3).
PageRow {
    id: see
    body: seeBody

    readonly property real maxTransparency: 1 - Preferences.minOpacity
    readonly property real transparency: 1 - Preferences.opacity

    ColumnLayout {
        id: seeBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.sm

        RowHeader { row: see.row }

        LevelControl {
            canMute: false
            value: see.transparency / see.maxTransparency
            valueText: Math.round(see.transparency * 100) + "%"
            onMoved: v => Preferences.setOpacity(1 - v * see.maxTransparency)
        }

        RowLayout {
            spacing: Theme.spacing.xs
            Repeater {
                model: [
                    { opacity: 1, label: I18n.t("Sólido") },
                    { opacity: 0.85, label: "15%" },
                    { opacity: 0.7, label: "30%" },
                    { opacity: 0.5, label: "50%" }
                ]
                PillButton {
                    required property var modelData
                    text: modelData.label
                    onClicked: Preferences.setOpacity(modelData.opacity)
                }
            }
        }

        BarText {
            Layout.fillWidth: true
            text: I18n.t("Vale para a barra, o launcher, o menu de sessão, o OSD e as notificações. Textos e ícones continuam sólidos.")
            bold: false
            wrapMode: Text.Wrap
            font.pixelSize: Theme.font.size.small
            color: Theme.colors.outline
        }
    }
}
