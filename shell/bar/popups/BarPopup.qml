import Quickshell
import QtQuick
import qs.config
import qs.theme
import qs.components

AnchoredPopup {
    id: root

    upward: anchorItem?.QsWindow.window?.atBottom ?? false
    sideways: anchorItem?.QsWindow.window?.popupSide ?? ""

    default property alias content: body.data
    property Item bodyItem: Item {
        id: body
        parent: root.card.contentItem
        anchors { top: parent?.top; topMargin: Theme.spacing.lg; horizontalCenter: parent?.horizontalCenter }
        implicitWidth: children.length > 0 ? children[0].implicitWidth : 0
        implicitHeight: children.length > 0 ? children[0].implicitHeight : 0
        width: implicitWidth
        height: implicitHeight
    }

    signal opened()

    function open(item) {
        anchorItem = item;
        animate = false;
        visible = true;
        opened();
        roomWidth = targetWidth;
        roomHeight = targetHeight;
        settle.restart();
    }
    Timer {
        id: settle
        interval: 150
        onTriggered: root.animate = root.visible
    }
    function toggle(item) {
        if (visible) close();
        else if (!justClosed()) open(item);
    }

    onKeyPressed: event => {
        if (event.key === Qt.Key_Escape) {
            close();
            event.accepted = true;
        }
    }

    readonly property real targetWidth: body.implicitWidth + Theme.spacing.lg * 2
    readonly property real targetHeight: body.implicitHeight + Theme.spacing.lg * 2
    property real roomWidth: 0
    property real roomHeight: 0
    onTargetWidthChanged: roomWidth = Math.max(roomWidth, targetWidth)
    onTargetHeightChanged: roomHeight = Math.max(roomHeight, targetHeight)
    property bool animate: false

    implicitWidth: Math.max(1, roomWidth) + pad * 2
    implicitHeight: Math.max(1, roomHeight) + pad * 2

    cardX: Math.round((innerWidth - cardWidth) / 2)
    cardY: upward && sideways === "" ? innerHeight - cardHeight : 0
    cardWidth: targetWidth
    cardHeight: targetHeight
    cardClip: true
    Behavior on cardWidth { enabled: root.animate; Anim {} }
    Behavior on cardHeight { enabled: root.animate; Anim {} }
}
