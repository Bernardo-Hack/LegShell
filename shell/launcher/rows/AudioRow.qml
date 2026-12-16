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
    id: audio
    body: audioBody
    clickable: true
    onActivated: audio.provider.useRow(audio.row, false)

    readonly property var node: row?.node ?? null
    readonly property bool isSink: row?.kind === "sink"
    readonly property bool inUse: row?.isDefault ?? false
    readonly property bool muted: node?.audio?.muted ?? false
    readonly property var card: row?.card ?? null
    readonly property bool menuOpen: menu.visible

    color: inUse ? Qt.alpha(Theme.colors.primary, focused ? 0.24 : 0.18)
        : focused ? Theme.colors.surfaceVariant : Qt.alpha(Theme.colors.surfaceVariant, 0.5)
    border.width: focused ? 2 : inUse ? 1 : 0
    border.color: focused ? Theme.colors.surfaceText : Qt.alpha(Theme.colors.primary, 0.6)

    WheelStep {
        onStepped: step => audio.provider.adjustRow(audio.row, step)
    }

    function toggleMenu() {
        audio.provider.focusAt(rowIndex);
        menu.toggle(card.profiles.map(p => ({
            text: p.description,
            value: p.name,
            buttonType: QsMenuButtonType.RadioButton,
            checked: p.name === card.active
        })), profileButton);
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
            onIconClicked: audio.provider.toggleMute(audio.node)
        }

        BarText {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacing.xs
            horizontalAlignment: Text.AlignHCenter
            text: Audio.nodeName(audio.node)
            elide: Text.ElideRight
        }
        BarText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: audio.muted ? I18n.t("mudo") : audio.inUse ? I18n.t("em uso") : I18n.t("⏎ usar")
            bold: false
            font.pixelSize: Theme.font.size.small
            color: audio.inUse && !audio.muted ? Theme.colors.primary : Theme.colors.outline
        }

        Rectangle {
            id: profileButton
            visible: audio.card !== null
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: audioBody.width
            Layout.topMargin: Theme.spacing.xs
            implicitWidth: profileContent.implicitWidth + Theme.spacing.md + Theme.spacing.sm
            implicitHeight: Theme.font.size.normal + 12
            radius: Theme.radius.pill(height)
            color: profileMouse.containsMouse || audio.menuOpen ? Qt.alpha(Theme.colors.primary, 0.25) : Qt.alpha(Theme.colors.primary, 0.12)
            border.width: audio.menuOpen ? 1 : 0
            border.color: Theme.colors.primary
            Behavior on color { ColorAnim { duration: Theme.anim.fast } }

            RowLayout {
                id: profileContent
                anchors { fill: parent; leftMargin: Theme.spacing.md; rightMargin: Theme.spacing.sm }
                spacing: Theme.spacing.xs
                BarText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: AudioCards.profileLabel(audio.card, audio.card?.active ?? "")
                    color: Theme.colors.primary
                    font.pixelSize: Theme.font.size.small
                }
                Icon { name: audio.menuOpen ? "chevron-up" : "chevron-down"; size: 14; color: Theme.colors.primary }
            }

            MouseArea {
                id: profileMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: audio.toggleMenu()
            }
        }
    }

    PopupMenu {
        id: menu
        onChosen: entry => AudioCards.setProfile(audio.card.name, entry.value)
        onVisibleChanged: {
            if (visible) Launcher.menu = menu;
            else if (Launcher.menu === menu) Launcher.menu = null;
        }
    }
    Connections {
        target: audio.provider
        ignoreUnknownSignals: true
        function onSelectRequested(key) { if (key === audio.row?.key && audio.card) audio.toggleMenu(); }
    }
    Connections {
        target: Launcher
        function onInPageChanged() { if (!Launcher.inPage) menu.close(); }
        function onOpenChanged() { menu.close(); }
    }
}
