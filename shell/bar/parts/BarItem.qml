import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components

Rectangle {
    id: root

    property string icon
    property string text: ""
    property color iconColor: Theme.colors.surfaceText
    property color textColor: Theme.colors.surfaceText
    property bool bold: true
    property int maxTextWidth: 250
    property string image: ""

    signal clicked(var mouse)
    signal scrolled(int steps)

    readonly property bool hovered: mouseArea.containsMouse
    readonly property bool hasText: text !== ""

    implicitHeight: Theme.bar.itemHeight
    implicitWidth: hasText ? row.implicitWidth + Theme.spacing.md * 2 : implicitHeight
    radius: Theme.radius.pill(height)

    color: hovered ? Theme.colors.surfaceVariant : Qt.alpha(Theme.colors.surfaceVariant, 0)
    Behavior on color { ColorAnim { duration: Theme.anim.fast } }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacing.sm

        Icon {
            name: root.icon
            color: root.iconColor
        }

        ClippingRectangle {
            visible: root.image !== "" && thumb.status === Image.Ready
            implicitWidth: root.implicitHeight - 8
            implicitHeight: implicitWidth
            radius: Theme.radius.sm
            color: "transparent"

            Image {
                id: thumb
                anchors.fill: parent
                source: root.image
                sourceSize: Qt.size(parent.width * 2, parent.height * 2)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }
        }

        BarText {
            visible: root.hasText
            text: root.text
            color: root.textColor
            bold: root.bold
            elide: Text.ElideRight
            Layout.maximumWidth: root.maxTextWidth
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: mouse => root.clicked(mouse)

        property real wheelAccum: 0
        onWheel: wheel => {
            wheelAccum += wheel.angleDelta.y;
            const steps = Math.trunc(wheelAccum / 120);
            if (steps !== 0) {
                root.scrolled(steps);
                wheelAccum -= steps * 120;
            }
        }
    }
}
