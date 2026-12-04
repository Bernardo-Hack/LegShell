import QtQuick
import qs.theme

// Lucide icon. Names at https://lucide.dev/icons
//
//   Icon { name: "wifi" }
//   Icon { name: "volume-2"; size: 18; color: Theme.colors.primary }
//
// It's a Text underneath, so "color" works and it can be animated with Behavior.
Text {
    id: root

    property string name
    property int size: Theme.font.size.icon

    // No name = no icon (no warning in the log)
    text: name ? Icons.get(name) : ""
    font.family: Icons.fontFamily
    font.pixelSize: size
    color: Theme.colors.surfaceText

    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
