import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

Rectangle {
    id: drop

    property string text
    property var swatch: undefined
    property int fontSize: Theme.font.size.normal
    property int minWidth: 0
    property var entries: []
    readonly property bool open: menu.visible

    signal clicked()
    signal chosen(var value)

    function toggle() { menu.toggle(entries, drop); }

    implicitWidth: Math.max(minWidth, content.implicitWidth + Theme.spacing.md * 2)
    implicitHeight: Theme.font.size.normal + 12
    radius: Theme.radius.pill(height)
    color: mouse.containsMouse || open ? Qt.alpha(Theme.colors.primary, 0.25) : Qt.alpha(Theme.colors.primary, 0.12)
    border.width: open ? 1 : 0
    border.color: Theme.colors.primary
    Behavior on color { ColorAnim {} }

    RowLayout {
        id: content
        anchors { fill: parent; leftMargin: Theme.spacing.md; rightMargin: Theme.spacing.sm }
        spacing: Theme.spacing.xs
        ColorSwatch {
            visible: drop.swatch !== undefined && drop.swatch !== null
            small: true
            colors: drop.swatch ?? null
        }
        BarText {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: drop.text
            color: Theme.colors.primary
            font.pixelSize: drop.fontSize
        }
        Icon { name: drop.open ? "chevron-up" : "chevron-down"; size: 14; color: Theme.colors.primary }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: drop.clicked()
    }

    PopupMenu {
        id: menu
        onChosen: entry => drop.chosen(entry.value)
        onVisibleChanged: {
            if (visible) Launcher.menu = menu;
            else if (Launcher.menu === menu) Launcher.menu = null;
        }
    }
    Connections {
        target: Launcher
        function onInPageChanged() { if (!Launcher.inPage) menu.close(); }
        function onOpenChanged() { menu.close(); }
    }
}
