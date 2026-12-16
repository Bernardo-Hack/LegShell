import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.theme
import qs.components

Item {
    id: ring

    property real value
    property bool muted
    property bool active: true
    property string icon
    property bool iconClickable: false
    property string text: Math.round(value * 100) + "%"
    readonly property int size: 96

    signal iconClicked

    implicitWidth: size
    implicitHeight: size

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Qt.alpha(Theme.colors.surfaceVariant, 0.9)
            strokeWidth: 6
            fillColor: "transparent"
            PathAngleArc {
                centerX: ring.size / 2; centerY: ring.size / 2
                radiusX: ring.size / 2 - 5; radiusY: ring.size / 2 - 5
                startAngle: 0; sweepAngle: 360
            }
        }
        ShapePath {
            strokeColor: ring.muted || !ring.active ? Theme.colors.outline : Theme.colors.primary
            strokeWidth: 6
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: ring.size / 2; centerY: ring.size / 2
                radiusX: ring.size / 2 - 5; radiusY: ring.size / 2 - 5
                startAngle: -90
                sweepAngle: 360 * Math.max(0, Math.min(1, ring.value))
                Behavior on sweepAngle { NumberAnimation { duration: Theme.anim.fast; easing.type: Easing.OutCubic } }
            }
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 2

        Icon {
            id: center
            Layout.alignment: Qt.AlignHCenter
            name: ring.icon
            size: 16
            color: ring.muted ? Theme.colors.outline
                : centerMouse.containsMouse ? Theme.colors.primary : Theme.colors.surfaceVariantText

            MouseArea {
                id: centerMouse
                anchors { fill: parent; margins: -4 }
                enabled: ring.iconClickable
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ring.iconClicked()
            }
        }
        BarText {
            Layout.alignment: Qt.AlignHCenter
            text: ring.text
            font.pixelSize: Theme.font.size.large
            color: ring.muted || !ring.active ? Theme.colors.surfaceVariantText : Theme.colors.surfaceText
        }
    }
}
