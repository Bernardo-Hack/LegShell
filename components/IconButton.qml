import QtQuick
import qs.theme

// Botão redondo com um ícone do Lucide e efeito de hover.
//
//   IconButton {
//       icon: "power"
//       iconColor: Theme.colors.error
//       onClicked: mouse => console.log("clicou com", mouse.button)
//   }
Rectangle {
    id: root

    property alias icon: iconItem.name
    property color iconColor: Theme.colors.surfaceText
    property int iconSize: Theme.font.size.icon

    // Sinal próprio: quem usa o botão escreve "onClicked: ..."
    signal clicked(var mouse)

    readonly property bool hovered: mouseArea.containsMouse

    implicitWidth: Theme.bar.itemHeight
    implicitHeight: Theme.bar.itemHeight
    radius: height / 2

    // Fundo aparece só no hover. Qt.alpha(cor, 0) = mesma cor, invisível,
    // pra animação de cor não passar por preto.
    color: hovered ? Theme.colors.hover : Qt.alpha(Theme.colors.hover, 0)
    Behavior on color { ColorAnimation { duration: Theme.anim.fast } }

    Icon {
        id: iconItem
        anchors.centerIn: parent
        size: root.iconSize
        color: root.hovered ? Theme.colors.hoverText : root.iconColor
        Behavior on color { ColorAnimation { duration: Theme.anim.fast } }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: mouse => root.clicked(mouse)
    }
}
