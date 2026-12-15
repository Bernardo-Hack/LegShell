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

        Flow {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm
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
                    accent: Math.abs(Preferences.opacity - modelData.opacity) < 0.005 ? Theme.colors.primary : Theme.colors.surfaceVariantText
                    onClicked: Preferences.setOpacity(modelData.opacity)
                }
            }
            Item {
                implicitWidth: blurRow.implicitWidth + Theme.spacing.sm
                implicitHeight: Theme.font.size.normal + 12
                RowLayout {
                    id: blurRow
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: Theme.spacing.sm
                    Icon { name: "droplets"; size: 14; color: Theme.colors.surfaceVariantText }
                    BarText {
                        text: I18n.t("Blur")
                        bold: false
                        font.pixelSize: Theme.font.size.small
                    }
                    ToggleSwitch {
                        checked: Preferences.blur
                        onToggled: {
                            see.provider.focusAt(see.rowIndex);
                            Preferences.setBlur(!Preferences.blur);
                        }
                    }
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
