import QtQuick
import QtQuick.Layouts
import qs.theme

// The password box of the lock / login screen and of the polkit dialog: a
// pill with a lock icon and the hidden text, its border red on an error.
//
//   PasswordField {
//       id: password
//       text: Lock.password
//       onEdited: text => Lock.password = text
//       checking: Lock.checking          // greyed out, "lock-keyhole" icon
//       error: Lock.error !== ""
//       placeholder: I18n.t("Senha")
//       submitButton: true               // a → button once something is typed
//       onAccepted: Lock.submit()        // Enter (or the button)
//       onCancelled: Lock.password = ""  // Esc
//   }
//
// password.field is the TextInput (forceActiveFocus, KeyNavigation.tab);
// backtab = where Shift+Tab goes from it.
Rectangle {
    id: root

    property string text
    property string placeholder
    property bool checking: false
    property bool error: false
    property bool showText: false       // typed text visible (a prompt that isn't secret)
    property bool submitButton: false
    property Item backtab: null
    readonly property alias field: input

    signal edited(string text)
    signal accepted()
    signal cancelled()

    implicitHeight: 44
    radius: Theme.radius.pill(height)
    color: Qt.alpha(Theme.colors.surface, 0.85)
    border.width: 1
    border.color: error ? Theme.colors.error
                : input.activeFocus ? Qt.alpha(Theme.colors.primary, 0.8)
                : Qt.alpha(Theme.colors.outline, 0.5)
    Behavior on border.color { ColorAnim {} }

    RowLayout {
        anchors { fill: parent; leftMargin: Theme.spacing.lg; rightMargin: Theme.spacing.md }
        spacing: Theme.spacing.md

        Icon {
            name: root.checking ? "lock-keyhole" : "lock"
            color: Theme.colors.surfaceVariantText
        }

        TextInput {
            id: input
            Layout.fillWidth: true
            focus: true
            echoMode: root.showText ? TextInput.Normal : TextInput.Password
            passwordCharacter: "●"
            enabled: !root.checking
            color: Theme.colors.surfaceText
            font.family: Theme.font.family
            font.pixelSize: Theme.font.size.large
            clip: true
            KeyNavigation.backtab: root.backtab

            text: root.text
            onTextEdited: root.edited(text)

            BarText {
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: root.placeholder
                bold: false
                font.pixelSize: Theme.font.size.large
                color: Theme.colors.outline
            }

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.accepted();
                else if (event.key === Qt.Key_Escape) root.cancelled();
                else return;
                event.accepted = true;
            }
        }

        // Same as Enter
        IconButton {
            icon: "arrow-right"
            visible: root.submitButton && root.text !== "" && !root.checking
            onClicked: root.accepted()
        }
    }
}
