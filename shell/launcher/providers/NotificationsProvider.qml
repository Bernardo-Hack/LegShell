import QtQuick
import qs.launcher
import qs.services
import qs.config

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

    readonly property var groupModes: [
        { value: "none", label: I18n.t("Nenhum"), icon: "list" },
        { value: "time", label: I18n.t("Horário"), icon: "clock" },
        { value: "app", label: I18n.t("App"), icon: "app-window" }
    ]
    readonly property var groupMode: groupModes.find(m => m.value === Preferences.notificationGroup) ?? groupModes[0]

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

    function search(text: string, limit: int): var {
        const query = normalize(text.trim());
        const own = limit < 0;
        const now = Time.minute;

        const items = Notifications.list
            .filter(n => !query || normalize([n.appName, n.summary, n.body].join(" ")).includes(query))
            .map(n => ({
                key: "notif:" + n.id,
                title: n.summary || n.appName || I18n.t("Notificação"),
                subtitle: [n.appName, Notifications.ago(n.id, now)].filter(t => t).join(" · "),
                iconSource: Notifications.iconFor(n),
                icon: "bell",
                notif: n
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
