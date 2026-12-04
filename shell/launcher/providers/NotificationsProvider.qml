import QtQuick
import qs.launcher
import qs.services
import qs.config

// "Notifications" section: the history (what arrived and hasn't been dismissed yet).
//   Enter = the app's default action (e.g. open the conversation)   Delete = dismiss
//   Shift+Delete twice = dismiss all
// In its own tab, a button above the list (NotificationsFilter) groups the
// list by time or by app (Preferences.notificationGroup; Ctrl+G cycles).
Provider {
    id: root

    key: "notifications"
    name: I18n.t("Notificações")
    icon: "bell"
    shortcut: "Super+N"
    maxInAll: 3
    hint: I18n.t("⏎ abrir   ⌦ dispensar   ⇧⌦ dispensar todas   ^G agrupar")
    canRemoveAll: true
    preview: Component { NotificationsPreview {} }
    listBar: Component { NotificationsFilter {} }

    // ===== Grouping (the bar above the list: NotificationsFilter; Ctrl+G) =====
    readonly property var groupModes: [
        { value: "none", label: I18n.t("Nenhum"), icon: "list" },
        { value: "time", label: I18n.t("Horário"), icon: "clock" },
        { value: "app", label: I18n.t("App"), icon: "app-window" }
    ]
    readonly property var groupMode: groupModes.find(m => m.value === Preferences.notificationGroup) ?? groupModes[0]

    // none → time → app → none
    function cycleGroup() {
        const i = groupModes.indexOf(groupMode);
        Preferences.setNotificationGroup(groupModes[(i + 1) % groupModes.length].value);
    }

    function handleKey(event): bool {
        if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_G) {
            cycleGroup();
            return true;
        }
        return false;
    }

    function appOf(n): string { return n.appName || I18n.t("Outros"); }

    // ===== Groups =====
    // By time: how long ago it arrived — 15-minute groups up to an hour,
    // then hourly up to 6 h, then today / yesterday / this week / older
    // (Time.minute: they move from group to group as time passes)
    function timeGroup(n, now: date): var {
        const at = Notifications.receivedAt[n.id] ?? now.getTime();
        const min = Math.max(0, Math.floor((now.getTime() - at) / 60000));
        if (min < 15) return { key: "m0", title: I18n.t("Últimos 15 min"), order: 0 };
        if (min < 60) {
            const from = Math.floor(min / 15) * 15;
            return { key: "m" + from, title: from === 45 ? I18n.t("45 min – 1 h") : I18n.t("%1–%2 min", from, from + 15), order: from / 15 };
        }
        const h = Math.floor(min / 60);
        if (h < 6) return { key: "h" + h, title: I18n.t("%1–%2 h", h, h + 1), order: 3 + h };
        const midnight = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
        const day = 24 * 3600 * 1000;
        if (at >= midnight) return { key: "today", title: I18n.t("Hoje"), order: 10 };
        if (at >= midnight - day) return { key: "yesterday", title: I18n.t("Ontem"), order: 11 };
        if (at >= midnight - 6 * day) return { key: "week", title: I18n.t("Esta semana"), order: 12 };
        return { key: "older", title: I18n.t("Mais antigas"), order: 13 };
    }

    // items → items with a header (header: true) before each group. The
    // list is newest first; groups keep that order (by app: the app with the
    // newest one first).
    function grouped(items, mode: string, now: date): var {
        const groups = [];
        const byKey = {};
        for (const item of items) {
            const g = mode === "time" ? timeGroup(item.notif, now)
                : { key: appOf(item.notif), title: appOf(item.notif), order: groups.length };
            if (!byKey[g.key]) {
                byKey[g.key] = { info: g, items: [] };
                groups.push(byKey[g.key]);
            }
            byKey[g.key].items.push(item);
        }
        if (mode === "time") groups.sort((a, b) => a.info.order - b.info.order);
        const out = [];
        for (const g of groups) {
            out.push({
                key: "notifgroup:" + mode + ":" + g.info.key, header: true,
                title: `${g.info.title} · ${g.items.length}`,
                icon: mode === "time" ? "clock" : "app-window"
            });
            for (const item of g.items) out.push(item);
        }
        return out;
    }

    // ===== Items =====
    // limit < 0 = its own tab (grouped); in All, just the newest few
    function search(text: string, limit: int): var {
        const query = normalize(text.trim());
        const own = limit < 0;
        const now = Time.minute;

        const items = Notifications.list
            .filter(n => !query || normalize([n.appName, n.summary, n.body].join(" ")).includes(query))
            .map(n => ({
                key: "notif:" + n.id,
                title: n.summary || n.appName || I18n.t("Notificação"),
                // Time.minute in the binding: "X min ago" updates by itself, once a
                // minute (Time.date would recompute the launcher's whole list every second)
                subtitle: [n.appName, Notifications.ago(n.id, now)].filter(t => t).join(" · "),
                iconSource: Notifications.iconFor(n),
                icon: "bell",
                notif: n // the Notification object (QObject: the reference is preserved)
            }));
        const mode = Preferences.notificationGroup;
        return own && mode !== "none" ? grouped(items, mode, now) : items;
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
