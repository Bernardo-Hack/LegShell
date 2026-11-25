import QtQuick
import qs.launcher
import qs.services

// Seção "Notificações": o histórico (o que chegou e ainda não foi dispensado).
//   Enter = ação padrão do app (ex.: abrir a conversa)   Shift+Delete = dispensar
Provider {
    key: "notifications"
    name: "Notificações"
    icon: "bell"
    maxInAll: 3
    hint: "⏎ abrir   ⇧⌦ dispensar"
    preview: Component { NotificationsPreview {} }

    function search(text: string): var {
        const query = normalize(text.trim());

        return Notifications.list
            .filter(n => !query || normalize([n.appName, n.summary, n.body].join(" ")).includes(query))
            .map(n => ({
                key: "notif:" + n.id,
                title: n.summary || n.appName || "Notificação",
                // Time.date no binding: o "há X min" se atualiza sozinho
                subtitle: [n.appName, Notifications.ago(n.id, Time.date)].filter(t => t).join(" · "),
                iconSource: Notifications.iconFor(n),
                icon: "bell",
                notif: n // o objeto Notification (QObject: a referência é preservada)
            }));
    }

    function activate(item, alt: bool) {
        const n = item.notif;
        const action = n.actions.find(a => a.identifier === "default");
        if (action) action.invoke();
        n.dismiss();
    }

    function remove(item): bool {
        item.notif.dismiss();
        return true;
    }
}
