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
    property bool vertical: false

    signal clicked(var mouse)
    signal scrolled(int steps)

    readonly property bool hovered: mouseArea.containsMouse
    readonly property bool hasText: text !== ""

    implicitHeight: vertical && hasText ? row.implicitHeight + Theme.spacing.sm * 2 : Theme.bar.itemHeight
    implicitWidth: vertical ? Math.max(Theme.bar.itemHeight, row.implicitWidth + Theme.spacing.sm * 2)
        : hasText ? row.implicitWidth + Theme.spacing.md * 2 : implicitHeight
    radius: Theme.radius.pill(vertical ? width : height)

    color: hovered ? Theme.colors.surfaceVariant : Qt.alpha(Theme.colors.surfaceVariant, 0)
    Behavior on color { ColorAnim { duration: Theme.anim.fast } }

    GridLayout {
        id: row
        anchors.centerIn: parent
        flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        columnSpacing: Theme.spacing.sm
        rowSpacing: 0

        Icon {
            Layout.alignment: Qt.AlignCenter
            name: root.icon
            color: root.iconColor
        }

        ClippingRectangle {
            Layout.alignment: Qt.AlignCenter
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
            Layout.alignment: Qt.AlignCenter
            visible: root.hasText
            text: root.text
            color: root.textColor
            bold: root.bold
            font.pixelSize: root.vertical ? Theme.font.size.small : Theme.font.size.normal
            elide: Text.ElideRight
            Layout.maximumWidth: root.vertical ? Theme.bar.mergedHeight - Theme.spacing.sm * 2 : root.maxTextWidth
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
