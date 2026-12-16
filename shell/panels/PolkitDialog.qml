import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services

// Password prompt for polkit (services/Polkit.qml): an app asked for admin rights.
// Card in the middle of the focused screen, the rest dimmed.
//   Enter = authenticate   Esc / Cancelar = refuse
Scope {
    OverlayWindow {
        id: window

        // The monitor it opened on, kept while it's open: following the focus,
        // it would jump to the other screen mid-typing
        property var shownOn: null
        screen: shownOn ?? Screens.focused
        Connections {
            target: Polkit
            function onActiveChanged() { window.shownOn = Polkit.active ? Screens.focused : null; }
        }

        // Exit like the launcher's: the window just goes away and Hyprland's
        // layer animation fades it out.
        visible: Polkit.active

        name: "qs-polkit"
        WlrLayershell.keyboardFocus: Polkit.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        onVisibleChanged: {
            if (!visible) return;
            opening.restart();
            password.field.forceActiveFocus();
        }

        PanelEnter { id: opening; target: card; backdrop: dim }

        // Dim (a click outside does nothing: the request has to be answered)
        Rectangle {
            id: dim
            anchors.fill: parent
            color: Theme.colors.scrim
            MouseArea { anchors.fill: parent }
        }

        Surface {
            id: card
            anchors.centerIn: parent
            width: 420
            height: content.implicitHeight + Theme.spacing.xl * 2
            radius: Theme.radius.lg * 2

            ColumnLayout {
                id: content
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.xl }
                spacing: Theme.spacing.md

                // Title
                RowLayout {
                    spacing: Theme.spacing.md
                    Rectangle {
                        implicitWidth: 40
                        implicitHeight: 40
                        radius: Theme.radius.pill(height)
                        color: Qt.alpha(Theme.colors.primary, 0.15)
                        Icon { anchors.centerIn: parent; name: "shield"; color: Theme.colors.primary }
                    }
                    BarText {
                        Layout.fillWidth: true
                        text: I18n.t("Autenticação necessária")
                        font.pixelSize: Theme.font.size.large
                    }
                }

                // What's being asked (written by the app / polkit)
                BarText {
                    Layout.fillWidth: true
                    text: Polkit.flow?.message ?? ""
                    bold: false
                    wrapMode: Text.Wrap
                    color: Theme.colors.surfaceText
                }
                HintText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: Polkit.flow?.actionId ?? ""
                    elide: Text.ElideMiddle
                }

                // Password (the lock screen's field)
                PasswordField {
                    id: password
                    Layout.fillWidth: true
                    Layout.topMargin: Theme.spacing.sm
                    showText: Polkit.flow?.responseVisible ?? false
                    checking: Polkit.checking
                    error: Polkit.error !== ""
                    // PAM's prompt is usually just "Password:"; ours is translated
                    placeholder: Polkit.checking ? I18n.t("Verificando…") : `${I18n.t("Senha")} (${Quickshell.env("USER")})`
                    text: Polkit.password
                    onEdited: text => Polkit.password = text
                    onAccepted: Polkit.submit()
                    onCancelled: Polkit.cancel()
                }

                // Error / Caps Lock
                HintText {
                    Layout.fillWidth: true
                    Layout.minimumHeight: implicitHeight
                    text: Polkit.error ? Polkit.error
                        : KeyboardLocks.capsLock ? I18n.t("Caps Lock ativado")
                        : " "
                    wrapMode: Text.Wrap
                    color: Polkit.error ? Theme.colors.error : Theme.colors.surfaceVariantText
                }

                // Buttons
                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: Theme.spacing.sm
                    PillButton {
                        implicitHeight: 32
                        text: I18n.t("Cancelar")
                        accent: Theme.colors.surfaceText
                        onClicked: Polkit.cancel()
                    }
                    PillButton {
                        implicitHeight: 32
                        text: I18n.t("Autenticar")
                        onClicked: Polkit.submit()
                    }
                }
            }
        }
    }
}
