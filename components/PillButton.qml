import QtQuick
import qs.theme

// Small rounded text button ("Usar", "50%"...), tinted with an accent color.
Rectangle {
    id: button

    property string text
    property color accent: Theme.colors.primary

    signal clicked

    implicitWidth: buttonLabel.implicitWidth + Theme.spacing.md * 2
    implicitHeight: Theme.font.size.normal + 12
    radius: Theme.radius.pill(height)
    color: buttonMouse.containsMouse ? Qt.alpha(accent, 0.25) : Qt.alpha(accent, 0.12)
    Behavior on color { ColorAnim { duration: Theme.anim.fast } }

    BarText {
        id: buttonLabel
        anchors.centerIn: parent
        text: button.text
        color: button.accent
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
