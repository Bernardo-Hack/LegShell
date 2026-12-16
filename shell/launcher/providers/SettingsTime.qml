import Quickshell
import QtQuick
import qs.config
import qs.services
import "../../config/TimeUtil.js" as TimeUtil

Scope {
    id: root

    required property var provider

    function languageRows(): var {
        const list = [{ key: "label:language", type: "label", title: I18n.t("Idioma") }];
        for (const l of I18n.languages) list.push({
            key: "language:" + l.code, type: "action", kind: "language", code: l.code,
            icon: Preferences.language === l.code ? "circle-check" : "languages",
            title: l.name,
            subtitle: Preferences.language === l.code ? I18n.t("em uso") : "",
            hint: ""
        });
        return list.concat(timeRows());
    }

    property string tzRegion: ""
    readonly property string shownRegion: tzRegion || SystemTime.regionOf(SystemTime.timezone)

    function zoneLabel(zone: string): string {
        const parts = zone.split("/");
        return (parts.length > 1 ? parts.slice(1) : parts).join(" / ").replace(/_/g, " ");
    }

    function utcOffset(): string { return TimeUtil.utcOffset(new Date(Time.minute)); }

    readonly property string timeFormat: Preferences.language === "en" ? "yyyy-MM-dd hh:mm:ss" : "dd/MM/yyyy hh:mm:ss"

    function parseTime(text: string): string {
        const t = text.trim().replace(/\s+/g, " ");
        let y, mo, d, rest;
        let m = t.match(/^(\d{1,2})\/(\d{1,2})\/(\d{4}) (.+)$/);
        if (m) [y, mo, d, rest] = [+m[3], +m[2], +m[1], m[4]];
        else if ((m = t.match(/^(\d{4})-(\d{1,2})-(\d{1,2}) (.+)$/))) [y, mo, d, rest] = [+m[1], +m[2], +m[3], m[4]];
        else {
            const today = new Date(Time.minute);
            [y, mo, d, rest] = [today.getFullYear(), today.getMonth() + 1, today.getDate(), t];
        }
        const hm = rest.match(/^(\d{1,2}):(\d{2})(?::(\d{2}))?$/);
        if (!hm) return "";
        const [h, mi, s] = [+hm[1], +hm[2], +(hm[3] ?? 0)];
        const date = new Date(y, mo - 1, d, h, mi, s);
        if (date.getFullYear() !== y || date.getMonth() !== mo - 1 || date.getDate() !== d
            || h > 23 || mi > 59 || s > 59) return "";
        const pad = TimeUtil.pad2;
        return `${y}-${pad(mo)}-${pad(d)} ${pad(h)}:${pad(mi)}:${pad(s)}`;
    }

    function timeRows(): var {
        const st = SystemTime;
        const cities = st.zones[root.shownRegion] ?? [];
        const status = !st.ntp ? I18n.t("acerto automático desligado")
            : st.synced ? I18n.t("sincronizado pela internet")
            : I18n.t("aguardando a sincronização");
        const list = [
            { key: "label:time", type: "label", title: I18n.t("Data e hora") },
            {
                key: "note:time", type: "note",
                title: `${Qt.formatDateTime(Time.minute, "hh:mm")} · ${root.zoneLabel(st.timezone)} (${root.utcOffset()}) · ${status}`
            },
            {
                key: "choice:ntp", type: "choice", kind: "ntp", icon: "refresh-cw", half: "left",
                title: I18n.t("Acertar o relógio"),
                current: st.ntp ? "auto" : "manual",
                options: [
                    { value: "auto", label: I18n.t("Automático") },
                    { value: "manual", label: I18n.t("Manual") }
                ]
            },
            {
                key: "choice:rtc", type: "choice", kind: "rtc", icon: "cpu", half: "right",
                title: I18n.t("Relógio da placa-mãe"),
                info: I18n.t("Hora local só se o Windows estiver instalado no mesmo computador (ele usa a hora local; o Linux, UTC). Mudar pede a senha de administrador."),
                current: st.localRtc ? "local" : "utc",
                options: [
                    { value: "utc", label: "UTC" },
                    { value: "local", label: I18n.t("Hora local") }
                ]
            },
            ...(st.ntp || !st.loaded ? [] : [{
                key: "input:settime", type: "input", kind: "settime", icon: "clock",
                title: I18n.t("Ajustar"),
                value: Qt.formatDateTime(Time.minute, root.timeFormat),
                placeholder: Qt.formatDateTime(Time.minute, root.timeFormat),
                hint: I18n.t("⏎ editar · DD/MM/AAAA hh:mm, ou só hh:mm (hoje)")
            }]),
            {
                key: "choice:tzregion", type: "choice", style: "select", kind: "tzregion", icon: "globe", half: "left",
                title: I18n.t("Região"),
                current: root.shownRegion,
                options: st.regions.filter(r => st.zones[r]).map(r => ({ value: r, label: r }))
            },
            {
                key: "choice:timezone", type: "choice", style: "select", kind: "timezone", icon: "map-pin", half: "right",
                title: I18n.t("Fuso horário"),
                current: cities.includes(st.timezone) ? st.timezone : "",
                options: cities.map(z => ({ value: z, label: root.zoneLabel(z) }))
            }
        ];
        if (st.error) list.splice(2, 0, { key: "note:timeerror", type: "note", title: I18n.t("Não foi possível mudar: %1", st.error) });
        if (!st.canNtp) list.splice(list.findIndex(r => r.key === "choice:ntp"), 1);
        return list;
    }

    function useRow(row, alt: bool): bool {
        if (row.type !== "action" || row.kind !== "language") return false;
        Preferences.setLanguage(row.code);
        return true;
    }

    function setChoice(kind: string, value: string): bool {
        if (kind === "ntp") SystemTime.setNtp(value === "auto");
        else if (kind === "rtc") SystemTime.setLocalRtc(value === "local");
        else if (kind === "tzregion") tzRegion = value === SystemTime.regionOf(SystemTime.timezone) ? "" : value;
        else if (kind === "timezone") {
            tzRegion = "";
            SystemTime.setTimezone(value);
        } else return false;
        return true;
    }

    function submitRow(row, text: string): var {
        if (row?.kind !== "settime") return null;
        const when = parseTime(text);
        if (!when) return I18n.t("Data ou hora inválida");
        SystemTime.setTime(when);
        return "";
    }

    Connections {
        target: Launcher
        function onOpenChanged() {
            if (Launcher.open) {
                SystemTime.refresh();
                SystemTime.loadZones();
            } else {
                root.tzRegion = "";
            }
        }
    }
}
