import QtQuick
import qs.theme
import qs.components
import qs.services

// Frame of a focusable row in a section page (PagePreview): highlighted when the
// launcher's cursor is on it (in the page, ↑/↓). The mouse moves the cursor too:
// moving over a row puts it there, so there's never a second highlight.
//
// Usage:
//   PageRow {
//       provider: root.provider
//       body: content
//       ColumnLayout { id: content; anchors { left/right/top: parent; margins: Theme.spacing.md } ... }
//   }
// "body" is what sets the row's height.
Rectangle {
    id: frame

    property var provider: null
    property var row
    property int rowIndex: -1
    property Item body: null
    property bool clickable: false    // true = clicking the row also "uses" it (⏎)

    // Only while the cursor is IN the page (on the list, the page shows no cursor)
    readonly property bool focused: provider !== null && Launcher.inPage && provider.focusRow === rowIndex

    signal activated

    implicitHeight: (body?.implicitHeight ?? 0) + Theme.spacing.md * 2
    radius: Theme.radius.md
    color: focused ? Theme.colors.surfaceVariant : Qt.alpha(Theme.colors.surfaceVariant, 0)
    border.width: focused ? 1 : 0
    border.color: Qt.alpha(Theme.colors.primary, 0.5)
    Behavior on color { ColorAnim { duration: Theme.anim.fast } }

    // Declared first = UNDER the content: clicking empty space focuses the row,
    // while the buttons and sliders on top still get their own clicks.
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
