import QtQuick
import qs.theme

// An on/off switch: a pill track with a round knob that slides.
//
//   ToggleSwitch { checked: Preferences.blur; onToggled: Preferences.setBlur(!Preferences.blur) }
//
// It doesn't flip "checked" itself: the owner changes the setting and the
// binding moves the knob (so it never shows a state the setting doesn't have).
Rectangle {
    id: root

    property bool checked
    // Keyboard cursor on it (the launcher's pages): a ring like the pills'
    property bool cursor: false

    signal toggled

    implicitWidth: 36
    implicitHeight: 20
    radius: height / 2
    color: checked ? Theme.colors.primary : Theme.colors.surfaceVariant
    border.width: cursor ? 2 : checked ? 0 : 1
    border.color: cursor ? Theme.colors.surfaceText : Theme.colors.outline
    Behavior on color { ColorAnim { duration: Theme.anim.fast } }

    Rectangle {
        width: root.height - 6
        height: width
        radius: width / 2
        y: 3
        x: root.checked ? root.width - width - 3 : 3
        color: root.checked ? Theme.colors.primaryText : Theme.colors.outline
        Behavior on x { Anim { duration: Theme.anim.fast } }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
