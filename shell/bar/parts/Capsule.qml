import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components

Rectangle {
    id: root

    default property alias content: row.data
    property int spacing: Theme.spacing.sm
    property int padding: Theme.spacing.md
    property bool vertical: false

    property bool clickable: false
    readonly property bool hovered: mouse.containsMouse
    signal clicked(var mouse)

    implicitWidth: vertical ? Math.max(Theme.bar.itemHeight, row.implicitWidth + Theme.spacing.sm * 2) : row.implicitWidth + padding * 2
    implicitHeight: vertical ? row.implicitHeight + padding * 2 : Theme.bar.itemHeight

    radius: Theme.radius.pill(vertical ? width : height)
    color: clickable && hovered ? Qt.alpha(Theme.colors.primary, 0.18) : Theme.colors.surfaceVariant
    Behavior on color { ColorAnim { duration: Theme.anim.fast } }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.clickable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: event => root.clicked(event)
    }

    GridLayout {
        id: row
        anchors.centerIn: parent
        flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rowSpacing: root.spacing
        columnSpacing: root.spacing

        function center() {
            for (const child of children) child.Layout.alignment = Qt.AlignCenter;
        }
        onChildrenChanged: center()
        Component.onCompleted: center()
    }
}
