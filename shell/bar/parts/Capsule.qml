import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components

Rectangle {
    id: root

    default property alias content: row.data
    property alias spacing: row.spacing
    property int padding: Theme.spacing.md

    property bool clickable: false
    readonly property bool hovered: mouse.containsMouse
    signal clicked(var mouse)

    implicitWidth: row.implicitWidth + padding * 2
    implicitHeight: Theme.bar.itemHeight

    radius: Theme.radius.pill(height)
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

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacing.sm
    }
}
