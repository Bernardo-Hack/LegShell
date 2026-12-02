pragma Singleton

import Quickshell
import Quickshell.Services.Notifications
import QtQuick
import qs.config

// Notification server (the "daemon" that receives notify-send, Discord, Firefox...).
// Only ONE program can be the server at a time: if Noctalia has its own
// enabled, this one receives nothing.
Singleton {
    id: root

    // ===== State =====
    property bool dnd: false          // Do not disturb: no popups (critical only)

    // History: everything that arrived and hasn't been dismissed yet.
    // Newest to oldest.
    readonly property var list: server.trackedNotifications.values.slice().reverse()
    readonly property int count: list.length

    // Popups visible right now, stored by ID (number), not by object:
    // same lesson as the session menu.
    property var popupIds: []
    readonly property var popups: list.filter(n => popupIds.includes(n.id))

    // Arrival time of each notification (id → Date.now()), for "5 min ago".
    property var receivedAt: ({})

    // `now` is only there so a binding calling this re-runs when the clock
    // changes (pass Time.minute); the count itself uses the exact time
    function ago(id: int, now: date): string {
        const t = receivedAt[id];
        if (!t) return "";
        const min = Math.floor((Date.now() - t) / 60000);
        if (min < 1) return I18n.t("agora");
        if (min < 60) return I18n.t("%1 min", min);
        return I18n.t("%1 h", Math.floor(min / 60));
    }

    // A notification's icon: its own image (e.g. contact photo) > app icon
    // > .desktop icon. "" if there's none.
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

    // ===== Actions =====
    function hidePopup(id: int) {
        popupIds = popupIds.filter(p => p !== id);
    }

    // A notification closed (dismissed, expired, closed by the app): drop what we
    // kept about it — these lists only grew before
    function forget(id: int) {
        if (popupIds.includes(id)) hidePopup(id);
        delete receivedAt[id];
    }

    function clearAll() {
        // slice(): copies the list, because dismiss() removes from the original during the loop
        for (const n of server.trackedNotifications.values.slice())
            n.dismiss();
        popupIds = [];
    }

    // How long a popup stays on screen: what the app asked for, or 5s. Critical ones stay until closed.
    function timeoutFor(n): int {
        if (n.urgency === NotificationUrgency.Critical) return 0;
        return n.expireTimeout > 0 ? n.expireTimeout : 5000;
    }

    // ===== The server =====
    NotificationServer {
        id: server

        // Tells apps what we know how to display.
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        keepOnReload: true // hot reload doesn't erase the notifications

        onNotification: n => {
            // "tracked" = keep it in the history (otherwise it disappears right away).
            n.tracked = true;
            root.receivedAt[n.id] = Date.now();
            const id = n.id;
            n.closed.connect(() => root.forget(id));

            const critical = n.urgency === NotificationUrgency.Critical;

            // After a reload, the server RE-SENDS the old notifications
            // (keepOnReload), marked with lastGeneration. They go back into the
            // history, but only critical ones come back on screen (they stay until closed).
            if (n.lastGeneration && !critical) return;
            if (!root.dnd || critical)
                root.popupIds = [...root.popupIds, n.id];
        }
    }
}
