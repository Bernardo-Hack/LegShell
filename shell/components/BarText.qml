import QtQuick
import qs.theme

// Default bar text: theme font, size and color, BOLD by default.
//
//   BarText { text: "12:00" }                 // bold
//   BarText { text: title; bold: false }      // regular
//
// Any Text property still works (color, elide, font.family...).
Text {
    property bool bold: true

    color: Theme.colors.surfaceText
    font.family: Theme.font.family
    font.pixelSize: Theme.font.size.normal
    font.weight: bold ? Theme.font.weight.bold : Theme.font.weight.normal
}
