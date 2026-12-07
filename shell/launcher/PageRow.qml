import QtQuick
import qs.theme
import qs.components
import qs.services

Rectangle {
    id: frame

    property var provider: null
    property var row
    property int rowIndex: -1
    property Item body: null
    property bool clickable: false

    readonly property bool focused: provider !== null && Launcher.inPage && provider.focusRow === rowIndex

    signal activated

    implicitHeight: (body?.implicitHeight ?? 0) + Theme.spacing.md * 2
    radius: Theme.radius.md
    color: focused ? Theme.colors.surfaceVariant : Qt.alpha(Theme.colors.surfaceVariant, 0)
    border.width: focused ? 1 : 0
    border.color: Qt.alpha(Theme.colors.primary, 0.5)
    Behavior on color { ColorAnim { duration: Theme.anim.fast } }

    MouseArea {
        id: frameMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: frame.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPositionChanged: mouse => {
            if (Launcher.pointerMoved(frameMouse, mouse.x, mouse.y)) frame.provider.focusAt(frame.rowIndex);
        }
        onClicked: {
            frame.provider.focusAt(frame.rowIndex);
            frame.activated();
        }
    }
}
