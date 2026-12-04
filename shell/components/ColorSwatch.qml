import QtQuick
import qs.theme

// A color scheme in miniature: its background with the 3 accent colors on it.
// The palettes and the matugen styles show it next to their names.
//
//   ColorSwatch { colors: ({ surface: "#131316", primary: "#c2c3f2", secondary: "...", tertiary: "..." }) }
//   ColorSwatch { colors: null }      // not known yet: "…"
//   ColorSwatch { small: true }       // in a menu
Rectangle {
    id: root

    // { surface, primary, secondary, tertiary } (null = still being made)
    property var colors: null
    property bool small: false

    readonly property int dot: small ? 9 : 12

    implicitWidth: small ? 44 : 64
    implicitHeight: small ? 16 : 22
    radius: Theme.radius.sm
    color: colors?.surface ?? "transparent"
    border.width: 1
    border.color: Qt.alpha(Theme.colors.outline, 0.4)

    Row {
        anchors.centerIn: parent
        spacing: root.small ? 3 : 4
        visible: root.colors !== null
        Repeater {
            model: ["primary", "secondary", "tertiary"]
            Rectangle {
                required property string modelData
                width: root.dot
                height: root.dot
                radius: Theme.radius.pill(root.dot)
                color: root.colors?.[modelData] ?? "transparent"
            }
        }
    }

    BarText {
        anchors.centerIn: parent
        visible: root.colors === null
        text: "…"
        font.pixelSize: Theme.font.size.small
        color: Theme.colors.outline
    }
}
