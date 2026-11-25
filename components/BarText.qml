import QtQuick
import qs.theme

// Texto padrão da barra: fonte, tamanho e cor do tema, em NEGRITO por padrão.
//
//   BarText { text: "12:00" }                 // negrito
//   BarText { text: título; bold: false }     // normal
//
// Qualquer propriedade de Text continua valendo (color, elide, font.family...).
Text {
    property bool bold: true

    color: Theme.colors.surfaceText
    font.family: Theme.font.family
    font.pixelSize: Theme.font.size.normal
    font.weight: bold ? Theme.font.weight.bold : Theme.font.weight.normal
}
