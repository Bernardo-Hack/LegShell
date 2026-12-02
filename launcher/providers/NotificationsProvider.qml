import QtQuick
import qs.launcher
import qs.services
import qs.config

// "Notifications" section: the history (what arrived and hasn't been dismissed yet).
//   Enter = the app's default action (e.g. open the conversation)   Delete = dismiss
//   Shift+Delete twice = dismiss all
Provider {
    key: "notifications"
    name: I18n.t("Notificações")
    icon: "bell"
    shortcut: "Super+N"
    maxInAll: 3
    hint: I18n.t("⏎ abrir   ⌦ dispensar   ⇧⌦ dispensar todas")
    canRemoveAll: true
    preview: Component { NotificationsPreview {} }

    function search(text: string): var {
        const query = normalize(text.trim());

        return Notifications.list
            .filter(n => !query || normalize([n.appName, n.summary, n.body].join(" ")).includes(query))
            .map(n => ({
                key: "notif:" + n.id,
                title: n.summary || n.appName || I18n.t("Notificação"),
                // Time.minute in the binding: "X min ago" updates by itself, once a
                // minute (Time.date would recompute the launcher's whole list every second)
                subtitle: [n.appName, Notifications.ago(n.id, Time.minute)].filter(t => t).join(" · "),
                iconSource: Notifications.iconFor(n),
                icon: "bell",
                notif: n // the Notification object (QObject: the reference is preserved)
            }));
    }

    function activate(item, alt: bool) {
        const n = item.notif;
        const action = n.actions.find(a => a.identifier === "default");
        if (action) action.invoke();
        n.dismiss();
    }

    function removeAll() { Notifications.clearAll(); }

    function remove(item): bool {
        item.notif.dismiss();
        return true;
    }
}
