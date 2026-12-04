import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services

// The Notificações tab's bar above the list (Provider.listBar): ONE button,
// as wide as the list, showing how the list is grouped; a click (or Ctrl+G) goes to the next way:
//   Agrupar: Nenhum → Horário → App → Nenhum
// Hidden with no notifications ("wanted": the launcher's Loader reads it).
ColumnLayout {
    id: root

    property var provider: null
    readonly property bool wanted: Notifications.list.length > 0
    readonly property var mode: provider?.groupMode ?? null

    spacing: Theme.spacing.sm

    // The whole list's width; the key on the right, inside it
    Rectangle {
        id: button
        Layout.fillWidth: true
        implicitHeight: Theme.font.size.normal + 12
        radius: Theme.radius.pill(height)
        color: mouse.containsMouse ? Qt.alpha(Theme.colors.primary, 0.25) : Qt.alpha(Theme.colors.primary, 0.12)
        Behavior on color { ColorAnim { duration: Theme.anim.fast } }

        RowLayout {
            anchors { fill: parent; leftMargin: Theme.spacing.md; rightMargin: Theme.spacing.md }
            spacing: Theme.spacing.xs

            Icon {
                name: root.mode?.icon ?? "layers"
                size: 14
                color: Theme.colors.primary
            }
            BarText {
                text: I18n.t("Agrupar") + ": "
                bold: false
                color: Theme.colors.surfaceVariantText
            }
            BarText {
                Layout.fillWidth: true
                text: root.mode?.label ?? ""
                color: Theme.colors.primary
                elide: Text.ElideRight
            }
            BarText {
                text: "Ctrl+G"
                bold: false
                font.pixelSize: Theme.font.size.small
                color: Theme.colors.outline
            }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.provider?.cycleGroup()
        }
    }

    // A line between the bar and the list
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Qt.alpha(Theme.colors.outline, 0.3)
    }
}
