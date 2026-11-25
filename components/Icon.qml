import QtQuick
import qs.theme

// Ícone do Lucide. Nomes em https://lucide.dev/icons
//
//   Icon { name: "wifi" }
//   Icon { name: "volume-2"; size: 18; color: Theme.colors.primary }
//
// É um Text por baixo, então "color" funciona e dá pra animar com Behavior.
Text {
    id: root

    property string name
    property int size: Theme.font.size.icon

    // Sem nome = sem ícone (sem aviso no log)
    text: name ? Icons.get(name) : ""
    font.family: Icons.fontFamily
    font.pixelSize: size
    color: Theme.colors.surfaceText

    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
