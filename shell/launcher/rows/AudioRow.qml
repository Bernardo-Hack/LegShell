import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher

PageRow {
    id: audio
    body: audioBody
    clickable: true
    onActivated: audio.provider.useRow(audio.row, false)

    readonly property var node: row?.node ?? null
    readonly property bool isSink: row?.kind === "sink"
    readonly property bool inUse: row?.isDefault ?? false
    readonly property bool muted: node?.audio?.muted ?? false
    readonly property var card: row?.card ?? null

    color: inUse ? Qt.alpha(Theme.colors.primary, focused ? 0.24 : 0.18)
        : focused ? Theme.colors.surfaceVariant : Qt.alpha(Theme.colors.surfaceVariant, 0.5)
    border.width: focused ? 2 : inUse ? 1 : 0
    border.color: focused ? Theme.colors.surfaceText : Qt.alpha(Theme.colors.primary, 0.6)

    WheelStep {
        onStepped: step => audio.provider.adjustRow(audio.row, step)
    }

    function toggleMenu() {
        audio.provider.focusAt(rowIndex);
        profileButton.toggle();
    }

    ColumnLayout {
        id: audioBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.xs

        LevelRing {
            Layout.alignment: Qt.AlignHCenter
            value: audio.node?.audio?.volume ?? 0
            muted: audio.muted
            icon: audio.muted ? (audio.isSink ? "volume-x" : "mic-off")
                : audio.isSink ? (audio.row?.icon ?? "speaker") : "mic"
            iconClickable: true
            onIconClicked: Audio.toggleNodeMute(audio.node)
        }

        BarText {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacing.xs
            horizontalAlignment: Text.AlignHCenter
            text: Audio.nodeName(audio.node)
            elide: Text.ElideRight
        }
        HintText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: audio.muted ? I18n.t("mudo") : audio.inUse ? I18n.t("em uso") : I18n.t("⏎ usar")
            color: audio.inUse && !audio.muted ? Theme.colors.primary : Theme.colors.outline
        }

        DropdownButton {
            id: profileButton
            visible: audio.card !== null
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: audioBody.width
            Layout.topMargin: Theme.spacing.xs
            fontSize: Theme.font.size.small
            text: AudioCards.profileLabel(audio.card, audio.card?.active ?? "")
            entries: (audio.card?.profiles ?? []).map(p => ({
                text: p.description,
                value: p.name,
                buttonType: QsMenuButtonType.RadioButton,
                checked: p.name === audio.card.active
            }))
            onClicked: audio.toggleMenu()
            onChosen: value => AudioCards.setProfile(audio.card.name, value)
        }
    }

    Connections {
        target: audio.provider
        ignoreUnknownSignals: true
        function onSelectRequested(key) { if (key === audio.row?.key && audio.card) audio.toggleMenu(); }
    }
}
