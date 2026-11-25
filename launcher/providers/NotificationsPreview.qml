import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

// Prévia da seção Notificações: controles (Não perturbe, limpar tudo) e o
// cartão completo da notificação selecionada (com os botões de ação do app).
// Aparece mesmo com a lista vazia, pra dar acesso ao "Não perturbe".
ColumnLayout {
    id: root

    property var entry // item selecionado (vem do launcher; null se a lista estiver vazia)

    readonly property var notif: entry?.notif ?? null

    spacing: Theme.spacing.md

    // ===== Controles =====
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        BarText {
            text: "Notificações"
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
        text: "Não perturbe ativado: só notificações críticas aparecem."
        bold: false
        wrapMode: Text.Wrap
        font.pixelSize: Theme.font.size.small
        color: Theme.colors.error
    }

    // ===== Cartão da selecionada =====
    // Loader: o NotificationCard exige uma notificação; com a lista vazia, nem cria.
    Loader {
        Layout.fillWidth: true
        active: root.notif !== null
        sourceComponent: NotificationCard {
            notification: root.notif
            color: Theme.colors.surfaceVariant
            border.width: 0
        }
    }

    // ===== Vazio =====
    ColumnLayout {
        Layout.fillWidth: true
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
            text: "Nenhuma notificação"
            bold: false
            color: Theme.colors.outline
        }
    }

    Item { Layout.fillHeight: true } // empurra tudo pra cima
}
