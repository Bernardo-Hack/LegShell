import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import "../config/TimeUtil.js" as TimeUtil

// What the lock screen AND the login screen show (on every monitor): the blurred
// wallpaper, the time and date, the user and the password field.
//   lock:  panels/LockScreen.qml, auth = Lock      (services/Lock.qml)
//   login: greeter.qml,           auth = Greeter   (services/Greeter.qml), greeter = true
// "auth" is the logic behind it; both have the same properties and functions
// (password, error, checking, unlocking, fadeDuration, user, submit(), closePreview()).
// The login screen also uses Greeter's sessions, session, nextSession() and power().
Item {
    id: root

    required property var auth
    property bool preview: false
    // Login screen: the user can be changed, plus session picker and power buttons
    property bool greeter: false

    // Fades in over the desktop when it appears, and out (revealing it) when the
    // password is accepted. Needs Hyprland's misc.session_lock_xray = true, so
    // the desktop is still drawn under the lock screen.
    property bool revealed: false
    Component.onCompleted: revealed = true
    opacity: revealed && !auth.unlocking ? 1 : 0
    Behavior on opacity { Anim { duration: root.auth.fadeDuration } }

    // ===== Background: the wallpaper, blurred and darkened =====
    Rectangle {
        anchors.fill: parent
        color: Theme.colors.surface   // if there's no wallpaper
    }
    Image {
        id: wallpaper
        anchors.fill: parent
        source: ColorScheme.wallpaperPath ? "file://" + ColorScheme.wallpaperPath : ""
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
        anchors.centerIn: parent
        width: 360
        spacing: Theme.spacing.md

        // Grows in a little on the way in, and keeps growing as it fades out
        scale: !root.revealed ? 0.97 : root.auth.unlocking ? 1.04 : 1
        Behavior on scale { Anim { duration: root.auth.fadeDuration } }

        BarText {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatTime(Time.minute, "HH:mm")
            font.pixelSize: 96
            color: "white"
        }
        BarText {
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: Theme.spacing.xl * 2
            // "quarta-feira, 26 de novembro" / "Wednesday, November 26"
            text: {
                const s = Qt.locale(I18n.locale).toString(Time.minute, I18n.language === "en" ? "dddd, MMMM d" : "dddd, d 'de' MMMM");
                return TimeUtil.capitalize(s);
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
                text: (root.auth.user.charAt(0) || "?").toUpperCase()
                font.pixelSize: 32
                color: Theme.colors.primaryText
            }
        }

        // User name. On the login screen it can be edited (click or Shift+Tab)
        TextInput {
            id: userField
            Layout.alignment: Qt.AlignHCenter
            Layout.minimumWidth: 120
            horizontalAlignment: TextInput.AlignHCenter
            readOnly: !root.greeter
            activeFocusOnPress: root.greeter
            text: root.auth.user
            onTextEdited: root.auth.user = text.trim()
            color: "white"
            font.family: Theme.font.family
            font.pixelSize: Theme.font.size.normal
            font.bold: true
            KeyNavigation.tab: field
            Keys.onReturnPressed: field.forceActiveFocus()
            Keys.onEnterPressed: field.forceActiveFocus()

            // Underline while editing
            Rectangle {
                anchors { left: parent.left; right: parent.right; top: parent.bottom; topMargin: 2 }
                height: 1
                color: Qt.alpha("white", 0.6)
                visible: userField.activeFocus
            }
        }

        // Password
        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacing.sm
            implicitHeight: 44
            radius: Theme.radius.pill(height)
            color: Qt.alpha(Theme.colors.surface, 0.85)
            border.width: 1
            border.color: root.auth.error ? Theme.colors.error
                        : field.activeFocus ? Qt.alpha(Theme.colors.primary, 0.8)
                        : Qt.alpha(Theme.colors.outline, 0.5)
            Behavior on border.color { ColorAnim {} }

            RowLayout {
                anchors { fill: parent; leftMargin: Theme.spacing.lg; rightMargin: Theme.spacing.md }
                spacing: Theme.spacing.md

                Icon {
                    name: root.auth.checking ? "lock-keyhole" : "lock"
                    color: Theme.colors.surfaceVariantText
                }

                TextInput {
                    id: field
                    Layout.fillWidth: true
                    focus: true
                    echoMode: TextInput.Password
                    passwordCharacter: "●"
                    enabled: !root.auth.checking
                    color: Theme.colors.surfaceText
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.size.large
                    clip: true
                    KeyNavigation.backtab: root.greeter ? userField : null

                    // Every monitor's field shows (and edits) the same password
                    text: root.auth.password
                    onTextEdited: root.auth.password = text

                    BarText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: field.text === ""
                        text: root.auth.checking ? I18n.t("Verificando…") : I18n.t("Senha")
                        bold: false
                        font.pixelSize: Theme.font.size.large
                        color: Theme.colors.outline
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            root.auth.submit();
                        } else if (event.key === Qt.Key_Escape) {
                            // Preview: Esc closes it. Otherwise Esc only clears the field.
                            if (root.preview) root.auth.closePreview();
                            else root.auth.password = "";
                        } else {
                            return;
                        }
                        event.accepted = true;
                    }
                }

                // Same as Enter
                IconButton {
                    icon: "arrow-right"
                    visible: root.auth.password !== "" && !root.auth.checking
                    onClicked: root.auth.submit()
                }
            }
        }

        // Status: error / caps lock / preview hint
        BarText {
            Layout.alignment: Qt.AlignHCenter
            Layout.minimumHeight: implicitHeight
            text: root.auth.error ? root.auth.error
                : KeyboardLocks.capsLock ? I18n.t("Caps Lock ativado")
                : root.preview ? I18n.t("Pré-visualização: a senha é verificada, mas nada fica bloqueado. Esc fecha.")
                : " "
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            Layout.fillWidth: true
            bold: false
            font.pixelSize: Theme.font.size.small
            color: root.auth.error ? Theme.colors.error : Qt.alpha("white", 0.7)
        }

        // Login screen: which session to start (click = next one)
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            visible: root.greeter && root.auth.sessions.length > 0
            implicitWidth: sessionRow.implicitWidth + Theme.spacing.lg * 2
            implicitHeight: 32
            radius: Theme.radius.pill(height)
            color: sessionMouse.containsMouse ? Qt.alpha("white", 0.15) : Qt.alpha("white", 0.08)
            Behavior on color { ColorAnim {} }

            RowLayout {
                id: sessionRow
                anchors.centerIn: parent
                spacing: Theme.spacing.sm
                Icon { name: "monitor"; size: 14; color: Qt.alpha("white", 0.8) }
                BarText {
                    text: root.greeter ? (root.auth.session?.name ?? "") : ""
                    bold: false
                    font.pixelSize: Theme.font.size.small
                    color: Qt.alpha("white", 0.8)
                }
                Icon {
                    visible: root.greeter && root.auth.sessions.length > 1
                    name: "chevrons-up-down"
                    size: 14
                    color: Qt.alpha("white", 0.6)
                }
            }

            MouseArea {
                id: sessionMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.auth.nextSession(1)
            }
        }
    }

    // ===== Login screen: power buttons (bottom right) =====
    RowLayout {
        visible: root.greeter
        anchors { right: parent.right; bottom: parent.bottom; margins: Theme.spacing.xl * 2 }
        spacing: Theme.spacing.md

        Repeater {
            model: [
                { icon: "rotate-ccw", action: "reboot", label: I18n.t("Reiniciar") },
                { icon: "power", action: "poweroff", label: I18n.t("Desligar") }
            ]

            Rectangle {
                required property var modelData
                implicitWidth: 44
                implicitHeight: 44
                radius: Theme.radius.pill(height)
                color: powerMouse.containsMouse ? Qt.alpha("white", 0.18) : Qt.alpha("white", 0.08)
                Behavior on color { ColorAnim {} }

                Icon { anchors.centerIn: parent; name: parent.modelData.icon; color: "white" }

                MouseArea {
                    id: powerMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.auth.power(parent.modelData.action)
                }
            }
        }
    }
}
