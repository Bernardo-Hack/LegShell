import Quickshell
import Quickshell.Hyprland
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
    PanelWindow {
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

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-polkit"
        WlrLayershell.keyboardFocus: Polkit.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        color: "transparent"

        onVisibleChanged: {
            if (!visible) return;
            opening.restart();
            field.forceActiveFocus();
        }

        PanelEnter { id: opening; target: card; backdrop: dim }

        // Dim (a click outside does nothing: the request has to be answered)
        Rectangle {
            id: dim
            anchors.fill: parent
            color: Qt.alpha("black", 0.45)
            MouseArea { anchors.fill: parent }
        }

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: 420
            height: content.implicitHeight + Theme.spacing.xl * 2
            radius: Theme.radius.lg * 2
            color: Theme.colors.panel
            border.width: 1
            border.color: Qt.alpha(Theme.colors.outline, 0.5)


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
                BarText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: Polkit.flow?.actionId ?? ""
                    bold: false
                    elide: Text.ElideMiddle
                    font.pixelSize: Theme.font.size.small
                    color: Theme.colors.outline
                }

                // Password (same look as the lock screen's)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.topMargin: Theme.spacing.sm
                    implicitHeight: 44
                    radius: Theme.radius.pill(height)
                    color: Qt.alpha(Theme.colors.surface, 0.85)
                    border.width: 1
                    border.color: Polkit.error ? Theme.colors.error
                                : field.activeFocus ? Qt.alpha(Theme.colors.primary, 0.8)
                                : Qt.alpha(Theme.colors.outline, 0.5)
                    Behavior on border.color { ColorAnim {} }

                    RowLayout {
                        anchors { fill: parent; leftMargin: Theme.spacing.lg; rightMargin: Theme.spacing.md }
                        spacing: Theme.spacing.md

                        Icon {
                            name: Polkit.checking ? "lock-keyhole" : "lock"
                            color: Theme.colors.surfaceVariantText
                        }

                        TextInput {
                            id: field
                            Layout.fillWidth: true
                            focus: true
                            echoMode: Polkit.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                            passwordCharacter: "●"
                            enabled: !Polkit.checking
                            color: Theme.colors.surfaceText
                            font.family: Theme.font.family
                            font.pixelSize: Theme.font.size.large
                            clip: true

                            text: Polkit.password
                            onTextEdited: Polkit.password = text

                            BarText {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: field.text === ""
                                // PAM's prompt is usually just "Password:"; ours is translated
                                text: Polkit.checking ? I18n.t("Verificando…")
                                    : `${I18n.t("Senha")} (${Quickshell.env("USER")})`
                                bold: false
                                font.pixelSize: Theme.font.size.large
                                color: Theme.colors.outline
                            }

                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) Polkit.submit();
                                else if (event.key === Qt.Key_Escape) Polkit.cancel();
                                else return;
                                event.accepted = true;
                            }
                        }
                    }
                }

                // Error / Caps Lock
                BarText {
                    Layout.fillWidth: true
                    Layout.minimumHeight: implicitHeight
                    text: Polkit.error ? Polkit.error
                        : KeyboardLocks.capsLock ? I18n.t("Caps Lock ativado")
                        : " "
                    wrapMode: Text.Wrap
                    bold: false
                    font.pixelSize: Theme.font.size.small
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
