import QtQuick
import qs.theme

// Small rounded text button ("Usar", "50%"...), in an accent color.
//
// Two looks, by the theme (Configurações → Aparência → Botões, Theme.surface.filledButtons):
//   tinted  the accent's color at 12% behind text in the accent (the default)
//   filled  a button with a strong accent (primary, secondary, tertiary,
//           error: an action, or the chosen option) is solid in it, with the
//           matching text color on top. Neutral ones (the options not chosen,
//           in surfaceVariantText / surfaceText) stay tinted either way.
Rectangle {
    id: button

    property string text
    property color accent: Theme.colors.primary

    signal clicked

    // Which strong accent it is: 0 primary, 1 secondary, 2 tertiary, 3 error, -1 none
    readonly property int strong: {
        const c = Theme.colors;
        return [c.primary, c.secondary, c.tertiary, c.error].findIndex(x => Qt.colorEqual(x, accent));
    }
    readonly property bool filled: Theme.surface.filledButtons && strong >= 0
    // The text color that goes on that solid accent
    readonly property color accentText: {
        const c = Theme.colors;
        return [c.primaryText, c.secondaryText, c.tertiaryText, c.errorText][Math.max(0, strong)];
    }

    implicitWidth: buttonLabel.implicitWidth + Theme.spacing.md * 2
    implicitHeight: Theme.font.size.normal + 12
    radius: Theme.radius.pill(height)
    color: filled ? (buttonMouse.containsMouse ? Qt.tint(accent, Qt.alpha(accentText, 0.15)) : accent)
        : buttonMouse.containsMouse ? Qt.alpha(accent, 0.25) : Qt.alpha(accent, 0.12)
    Behavior on color { ColorAnim { duration: Theme.anim.fast } }

    BarText {
        id: buttonLabel
        anchors.centerIn: parent
        text: button.text
        color: button.filled ? button.accentText : button.accent
        font.pixelSize: Theme.font.size.normal
    }

    MouseArea {
        id: buttonMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
