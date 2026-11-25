import QtQuick
import QtQuick.Layouts
import qs.theme

// Item clicável da barra: ícone + texto opcional, com hover, clique e rolagem.
// Base dos widgets de volume, rede, mídia...
//
//   BarItem {
//       icon: "volume-2"
//       text: "50%"
//       onClicked: mouse => ...
//       onScrolled: steps => ...   // +1 = rodinha pra cima, -1 = pra baixo
//   }
Rectangle {
    id: root

    property string icon
    property string text: ""
    property color iconColor: Theme.colors.surfaceText
    property color textColor: Theme.colors.surfaceText
    property bool bold: true
    property int maxTextWidth: 250

    signal clicked(var mouse)
    signal scrolled(int steps)

    readonly property bool hovered: mouseArea.containsMouse
    readonly property bool hasText: text !== ""

    // Só ícone = botão redondo. Com texto = pílula do tamanho do conteúdo.
    implicitHeight: Theme.bar.itemHeight
    implicitWidth: hasText ? row.implicitWidth + Theme.spacing.md * 2 : implicitHeight
    radius: height / 2

    color: hovered ? Theme.colors.surfaceVariant : Qt.alpha(Theme.colors.surfaceVariant, 0)
    Behavior on color { ColorAnimation { duration: Theme.anim.fast } }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacing.sm

        Icon {
            name: root.icon
            color: root.iconColor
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

        // Mesmo acumulador dos workspaces: 120 = um "clique" da rodinha.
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
