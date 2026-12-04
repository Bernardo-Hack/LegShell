import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services
import qs.config

// Notifications section preview: controls (Do not disturb, clear all) and the
// full card of the selected notification (with the app's action buttons).
// Shows even when the list is empty, to give access to "Do not disturb".
ColumnLayout {
    id: root

    property var entry // selected item (comes from the launcher; null if the list is empty)

    readonly property var notif: entry?.notif ?? null

    spacing: Theme.spacing.md

    // ===== Controls =====
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        BarText {
            text: I18n.t("Notificações")
            font.pixelSize: Theme.font.size.large
        }
        BarText {
            visible: Notifications.count > 0
            text: Notifications.count
            color: Theme.colors.outline
        }
        Item { Layout.fillWidth: true }

        IconButton {
            icon: Notifications.dnd ? "bell-off" : "bell"
            iconColor: Notifications.dnd ? Theme.colors.error : Theme.colors.surfaceText
            onClicked: Notifications.dnd = !Notifications.dnd
        }
        IconButton {
            icon: "trash-2"
            visible: Notifications.count > 0
            onClicked: Notifications.clearAll()
        }
    }

    BarText {
        Layout.fillWidth: true
        visible: Notifications.dnd
        text: I18n.t("Não perturbe ativado: só notificações críticas aparecem.")
        bold: false
        wrapMode: Text.Wrap
        font.pixelSize: Theme.font.size.small
        color: Theme.colors.error
    }

    // ===== Card of the selected one =====
    // Loader: NotificationCard requires a notification; with an empty list, it isn't created.
    Loader {
        Layout.fillWidth: true
        active: root.notif !== null
        sourceComponent: NotificationCard {
            notification: root.notif
            color: Theme.colors.surfaceVariant
            border.width: 0
        }
    }

    // ===== Empty =====
    ColumnLayout {
        Layout.fillWidth: true
        // (only centered things inside: without this the layout is capped at
        // the text's width and sits on the left)
        Layout.maximumWidth: Number.POSITIVE_INFINITY
        Layout.topMargin: Theme.spacing.xl
        visible: Notifications.count === 0
        spacing: Theme.spacing.md

        Icon {
            Layout.alignment: Qt.AlignHCenter
            name: "inbox"
            size: 32
            color: Theme.colors.outline
        }
        BarText {
            Layout.alignment: Qt.AlignHCenter
            text: I18n.t("Nenhuma notificação")
            bold: false
            color: Theme.colors.outline
        }
    }

    Item { Layout.fillHeight: true } // pushes everything up
}
