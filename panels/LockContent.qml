import Quickshell
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services

// What the lock screen shows (on every monitor): the blurred wallpaper, the time
// and date, the user and the password field. Used by the real lock
// (WlSessionLockSurface) and by the preview window — see panels/LockScreen.qml.
Item {
    id: root

    property bool preview: false

    // Fades in over the desktop when it appears, and out (revealing it) when the
    // password is accepted. Needs Hyprland's misc.session_lock_xray = true, so
    // the desktop is still drawn under the lock screen.
    property bool revealed: false
    Component.onCompleted: revealed = true
    opacity: revealed && !Lock.unlocking ? 1 : 0
    Behavior on opacity { Anim { duration: Lock.fadeDuration } }

    // ===== Background: the wallpaper, blurred and darkened =====
    Rectangle {
        anchors.fill: parent
        color: Theme.colors.surface   // if there's no wallpaper
    }
    Image {
        id: wallpaper
        anchors.fill: parent
        source: ColorScheme.settings.wallpaper ? "file://" + ColorScheme.settings.wallpaper : ""
        sourceSize: Qt.size(width / 2, height / 2)   // it gets blurred anyway: half size is plenty
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: wallpaper
        blurEnabled: true
        blur: 1
        blurMax: 64
        autoPaddingEnabled: false
    }
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha("black", 0.45)
    }

    // ===== Time / date / user / password =====
    ColumnLayout {
        id: content
        anchors.centerIn: parent
        width: 360
        spacing: Theme.spacing.md

        // Grows in a little on the way in, and keeps growing as it fades out
        scale: !root.revealed ? 0.97 : Lock.unlocking ? 1.04 : 1
        Behavior on scale { Anim { duration: Lock.fadeDuration } }

        BarText {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatTime(Time.date, "HH:mm")
            font.pixelSize: 96
            color: "white"
        }
        BarText {
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: Theme.spacing.xl * 2
            // "quarta-feira, 26 de novembro" / "Wednesday, November 26"
            text: {
                const s = Qt.locale(I18n.locale).toString(Time.date, I18n.language === "en" ? "dddd, MMMM d" : "dddd, d 'de' MMMM");
                return s.charAt(0).toUpperCase() + s.slice(1);
            }
            bold: false
            font.pixelSize: Theme.font.size.large
            color: Qt.alpha("white", 0.8)
        }

        // Avatar: the user's initial
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 72
            implicitHeight: 72
            radius: Theme.radius.pill(height)
            color: Theme.colors.primary

            BarText {
                anchors.centerIn: parent
                text: (Lock.user.charAt(0) || "?").toUpperCase()
                font.pixelSize: 32
                color: Theme.colors.primaryText
            }
        }
        BarText {
            Layout.alignment: Qt.AlignHCenter
            text: Lock.user
            color: "white"
        }

        // Password
        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacing.sm
            implicitHeight: 44
            radius: Theme.radius.pill(height)
            color: Qt.alpha(Theme.colors.surface, 0.85)
            border.width: 1
            border.color: Lock.error ? Theme.colors.error
                        : field.activeFocus ? Qt.alpha(Theme.colors.primary, 0.8)
                        : Qt.alpha(Theme.colors.outline, 0.5)
            Behavior on border.color { ColorAnim {} }

            RowLayout {
                anchors { fill: parent; leftMargin: Theme.spacing.lg; rightMargin: Theme.spacing.md }
                spacing: Theme.spacing.md

                Icon {
                    name: Lock.checking ? "lock-keyhole" : "lock"
                    color: Theme.colors.surfaceVariantText
                }

                TextInput {
                    id: field
                    Layout.fillWidth: true
                    focus: true
                    echoMode: TextInput.Password
                    passwordCharacter: "●"
                    enabled: !Lock.checking
                    color: Theme.colors.surfaceText
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.size.large
                    clip: true

                    // Every monitor's field shows (and edits) the same password
                    text: Lock.password
                    onTextEdited: Lock.password = text

                    BarText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: field.text === ""
                        text: Lock.checking ? I18n.t("Verificando…") : I18n.t("Senha")
                        bold: false
                        font.pixelSize: Theme.font.size.large
                        color: Theme.colors.outline
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            Lock.submit();
                        } else if (event.key === Qt.Key_Escape) {
                            // Preview: Esc closes it. Locked: Esc only clears the field.
                            if (root.preview) Lock.closePreview();
                            else Lock.password = "";
                        } else {
                            return;
                        }
                        event.accepted = true;
                    }
                }

                // Same as Enter
                IconButton {
                    icon: "arrow-right"
                    visible: Lock.password !== "" && !Lock.checking
                    onClicked: Lock.submit()
                }
            }
        }

        // Status: error / caps lock / preview hint
        BarText {
            Layout.alignment: Qt.AlignHCenter
            Layout.minimumHeight: implicitHeight
            text: Lock.error ? Lock.error
                : KeyboardLocks.capsLock ? I18n.t("Caps Lock ativado")
                : root.preview ? I18n.t("Pré-visualização: a senha é verificada, mas nada fica bloqueado. Esc fecha.")
                : " "
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            Layout.fillWidth: true
            bold: false
            font.pixelSize: Theme.font.size.small
            color: Lock.error ? Theme.colors.error : Qt.alpha("white", 0.7)
        }
    }
}
