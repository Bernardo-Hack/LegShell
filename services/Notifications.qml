pragma Singleton

import Quickshell
import Quickshell.Services.Notifications
import QtQuick

// Servidor de notificações (o "daemon" que recebe o notify-send, Discord, Firefox...).
// Só UM programa pode ser o servidor por vez: se o Noctalia estiver com o dele
// ligado, este não recebe nada.
Singleton {
    id: root

    // ===== Estado =====
    property bool dnd: false          // Não perturbe: sem popups (só críticas)

    // Histórico: tudo que chegou e ainda não foi dispensado.
    // Do mais novo pro mais velho.
    readonly property var list: server.trackedNotifications.values.slice().reverse()
    readonly property int count: list.length

    // Popups visíveis agora, guardados pelo ID (número), não pelo objeto:
    // mesma lição do menu de sessão.
    property var popupIds: []
    readonly property var popups: list.filter(n => popupIds.includes(n.id))

    // Horário de chegada de cada notificação (id → Date.now()), pro "há 5 min".
    property var receivedAt: ({})

    function ago(id: int, now: date): string {
        const t = receivedAt[id];
        if (!t) return "";
        const min = Math.floor((now - t) / 60000);
        if (min < 1) return "agora";
        if (min < 60) return `${min} min`;
        return `${Math.floor(min / 60)} h`;
    }

    // Ícone de uma notificação: imagem dela (ex.: foto de contato) > ícone do app
    // > ícone do .desktop. "" se não tiver nenhum.
    function iconFor(n): string {
        if (!n) return "";
        if (n.image) return n.image;
        if (n.appIcon) {
            if (n.appIcon.startsWith("/")) return "file://" + n.appIcon;
            if (n.appIcon.includes("://")) return n.appIcon;
            return Quickshell.iconPath(n.appIcon, true);
        }
        const entry = n.desktopEntry ? DesktopEntries.byId(n.desktopEntry) : null;
        return entry ? Quickshell.iconPath(entry.icon, true) : "";
    }

    // ===== Ações =====
    function hidePopup(id: int) {
        popupIds = popupIds.filter(p => p !== id);
    }

    function clearAll() {
        // slice(): copia a lista, porque dismiss() remove da original durante o loop
        for (const n of server.trackedNotifications.values.slice())
            n.dismiss();
        popupIds = [];
    }

    // Tempo do popup na tela: o que o app pediu, ou 5s. Críticas ficam até fechar.
    function timeoutFor(n): int {
        if (n.urgency === NotificationUrgency.Critical) return 0;
        return n.expireTimeout > 0 ? n.expireTimeout : 5000;
    }

    // ===== O servidor =====
    NotificationServer {
        id: server

        // Diz aos apps o que sabemos mostrar.
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        keepOnReload: true // hot reload não apaga as notificações

        onNotification: n => {
            // "tracked" = guardar no histórico (senão ela some na hora).
            n.tracked = true;
            root.receivedAt[n.id] = Date.now();

            const critical = n.urgency === NotificationUrgency.Critical;

            // Depois de um reload, o servidor REENVIA as notificações antigas
            // (keepOnReload), marcadas com lastGeneration. Elas voltam pro
            // histórico, mas só as críticas voltam pra tela (elas ficam até fechar).
            if (n.lastGeneration && !critical) return;
            if (!root.dnd || critical)
                root.popupIds = [...root.popupIds, n.id];
        }
    }
}
