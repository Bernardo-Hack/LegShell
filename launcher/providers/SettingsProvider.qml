import Quickshell
import QtQuick
import qs.config
import qs.launcher
import qs.services
import qs.theme

// "Configurações" section: the shell's OWN settings (not the computer's —
// that's the Hardware section; the one exception is the clock, next to the
// language: services/SystemTime.qml).
//   Aparência  colors (palette / wallpaper, dark / light / automatic, matugen
//              style), rounded corners, transparency, and the palette list
//   Posição    where the bar, the notifications and the OSD sit (presets, or
//              dragged anywhere: services/Placement.qml)
//   Wallpaper  pick an image from Preferences.wallpaperDir
//   Fonte      font of the bar and panels
//   Clima      the city for the clock panel's weather (Open-Meteo), °C / °F
//   Idioma e hora  interface language; the computer's time zone, automatic
//              time (NTP) and the motherboard clock (UTC / local)
//
// Same page machinery as Hardware (launcher/PagedProvider.qml).
PagedProvider {
    id: root

    key: "settings"
    name: I18n.t("Configurações")
    icon: "settings"
    shortcut: "Super+Z"
    tab: "system"   // shares "Sistema" with Hardware
    maxInAll: 3
    allNeedsQuery: true

    // ===== Categories =====
    function search(text: string): var {
        const query = normalize(text.trim());
        const scheme = ColorScheme.settings;
        const categories = [
            {
                key: "settings:appearance",
                kind: "appearance",
                title: I18n.t("Aparência"),
                subtitle: [
                    scheme.source === "wallpaper" ? I18n.t("Wallpaper") : scheme.palette,
                    AutoTheme.enabled ? I18n.t("Automático") : scheme.mode === "dark" ? I18n.t("Escuro") : I18n.t("Claro"),
                    I18n.t("Cantos") + " " + I18n.t("%1 px", Preferences.radius),
                    I18n.t("Transparência") + " " + Math.round((1 - Preferences.opacity) * 100) + "%"
                ].join(" · "),
                icon: "palette",
                words: "aparencia tema theme cores paleta colors escuro claro dark light automatico auto matugen "
                    + "cantos arredondados raio radius corners transparencia transparency " + ColorScheme.palettes.join(" ")
            },
            {
                key: "settings:position",
                kind: "position",
                title: I18n.t("Posição"),
                subtitle: I18n.t("Barra") + " " + positionLabel("bar", Preferences.barPosition).toLowerCase()
                    + " · " + I18n.t("Notificações") + " " + positionLabel("notifications", Preferences.notificationPosition).toLowerCase(),
                icon: "layout-dashboard",
                words: "posicao lugar painel paineis barra bar notificacoes notifications osd volume canto topo base cima baixo position panels launcher tamanho largura altura size"
            },
            {
                key: "settings:wallpaper",
                kind: "wallpaper",
                title: I18n.t("Wallpaper"),
                subtitle: scheme.wallpaper.split("/").pop() || "—",
                icon: "image",
                words: "papel de parede fundo background imagem"
            },
            {
                key: "settings:font",
                kind: "font",
                title: I18n.t("Fonte"),
                subtitle: `${Preferences.fontFamily} · ${I18n.t("%1 px", Preferences.fontSize)}`,
                icon: "type",
                words: "fonte font letra tipografia typography texto text tamanho size"
            },
            {
                key: "settings:weather",
                kind: "weather",
                title: I18n.t("Clima"),
                subtitle: Preferences.weatherPlace
                    ? `${Preferences.weatherPlace.name} · ${Preferences.weatherUnit === "f" ? "°F" : "°C"}`
                    : I18n.t("nenhuma cidade"),
                icon: "cloud-sun",
                words: "clima tempo weather previsao forecast temperatura cidade city open-meteo"
            },
            {
                key: "settings:language",
                kind: "language",
                title: I18n.t("Idioma e hora"),
                subtitle: [I18n.languages.find(l => l.code === Preferences.language)?.name ?? "",
                           zoneLabel(SystemTime.timezone)].filter(s => s).join(" · "),
                icon: "languages",
                words: "lingua language portugues english ingles hora horario relogio data fuso timezone time clock date ntp rtc"
            }
        ];

        return categories
            .filter(c => !query || normalize([c.title, c.subtitle, c.words].join(" ")).includes(query))
            .map(c => Object.assign(c, { provider: root }));
    }

    // ===== Pages =====
    function rows(kind: string): var {
        switch (kind) {
        case "appearance": return themeRows();
        case "position": return positionRows();
        case "wallpaper": return wallpaperRows();
        case "font": return fontRows();
        case "weather": return weatherRows();
        case "language": return languageRows();
        }
        return [];
    }


    // --- Posição ---
    // A "select" per panel (one line each; ⏎ opens the list)
    function positionRows(): var {
        const select = (panel, icon, title, current) => ({
            key: "position:" + panel, type: "choice", style: "select", kind: "position:" + panel,
            icon, title, current,
            options: Preferences.positionOptions[panel].map(v => ({ value: v, label: positionLabel(panel, v) }))
        });
        return [
            select("bar", Preferences.barPosition === "bottom" ? "panel-bottom" : "panel-top", I18n.t("Barra"), Preferences.barPosition),
            select("notifications", "bell", I18n.t("Notificações"), Preferences.notificationPosition),
            select("osd", "volume-2", I18n.t("Indicador de volume/brilho"), Preferences.osdPosition),
            { key: "label:launcher", type: "label", title: I18n.t("Launcher") },
            select("launcher", "layout-grid", I18n.t("Posição do launcher"), Preferences.launcherPosition),
            {
                key: "placement:launcher", type: "action", kind: "placement", panel: "launcher",
                icon: "scaling",
                title: I18n.t("Tamanho e posição…"),
                subtitle: launcherSizeText(),
                hint: I18n.t("⏎ ajustar")
            }
        ];
    }

    // "1040 × 590 (padrão) · lista 40%" — the default size follows the text size
    function launcherSizeText(): string {
        const w = Preferences.launcherWidth || Launcher.defaultWidth;
        const h = Preferences.launcherHeight || Launcher.defaultHeight;
        const isDefault = !Preferences.launcherWidth && !Preferences.launcherHeight;
        return `${w} × ${h}` + (isDefault ? " " + I18n.t("(padrão)") : "")
            + "   ·   " + I18n.t("lista") + " " + Preferences.launcherList + "%";
    }

    // "bottom-left" → "Embaixo à esquerda"; the OSD's "center" is the middle of the screen
    function positionLabel(panel: string, value: string): string {
        return ({
            "top": panel === "launcher" ? I18n.t("Em cima, no centro") : I18n.t("Em cima"),
            "bottom": I18n.t("Embaixo"),
            "center": panel === "launcher" ? I18n.t("No centro da tela") : I18n.t("No meio da tela"),
            "top-left": I18n.t("Em cima à esquerda"),
            "top-center": I18n.t("Em cima no centro"),
            "top-right": I18n.t("Em cima à direita"),
            "bottom-left": I18n.t("Embaixo à esquerda"),
            "bottom-center": I18n.t("Embaixo no centro"),
            "bottom-right": I18n.t("Embaixo à direita"),
            "custom": customLabel(panel)
        })[value] ?? value;
    }

    // "Personalizado (812, 40)" once placed; "Personalizado…" before that
    function customLabel(panel: string): string {
        const c = Preferences.customPosition(panel);
        return c ? I18n.t("Personalizado (%1, %2)", c.x, c.y) : I18n.t("Personalizado…");
    }

    // --- Aparência: colors, then corners and transparency, then the palettes ---
    function themeRows(): var {
        const s = ColorScheme.settings;
        const list = [
            { key: "label:colors", type: "label", title: I18n.t("Cores") },
            // Side by side (half): ←/→ walk from one's options into the other's
            {
                key: "choice:source", type: "choice", kind: "source", icon: "wand-sparkles", half: "left",
                title: I18n.t("Fonte das cores"),
                current: s.source,
                options: [{ value: "palette", label: I18n.t("Paleta") }, { value: "wallpaper", label: I18n.t("Wallpaper") }]
            },
            {
                key: "choice:mode", type: "choice", kind: "mode", icon: "sun-moon", half: "right",
                title: I18n.t("Modo"),
                current: AutoTheme.enabled ? "auto" : s.mode,
                options: [
                    { value: "dark", label: I18n.t("Escuro") },
                    { value: "light", label: I18n.t("Claro") },
                    { value: "auto", label: I18n.t("Automático") }
                ]
            }
        ];
        // Automatic: by the sun (weather city) or fixed hours
        if (AutoTheme.enabled) {
            const at = AutoTheme;
            list.push({
                key: "choice:automode", type: "choice", kind: "automode", icon: "sunrise",
                title: I18n.t("Claro durante"),
                current: at.settings.mode,
                options: [{ value: "sun", label: I18n.t("O dia (sol)") }, { value: "time", label: I18n.t("Horário fixo") }]
            });
            if (at.settings.mode === "sun") list.push({
                key: "note:autotheme", type: "note",
                title: at.usingSun
                    ? I18n.t("Hoje em %1: claro das %2 às %3 (nascer e pôr do sol, calculados aqui, sem internet).",
                             at.place.name, at.formatTime(at.today.from), at.formatTime(at.today.to))
                    : I18n.t("Escolha a cidade em Configurações → Clima para seguir o sol; até lá vale o horário fixo.")
            });
            if (at.settings.mode === "time" || !at.usingSun) {
                list.push({ key: "autotheme:light", type: "time", which: "lightAt", icon: "sun", title: I18n.t("Claro a partir de"),
                            text: at.formatTime(at.settings.lightAt) });
                list.push({ key: "autotheme:dark", type: "time", which: "darkAt", icon: "moon", title: I18n.t("Escuro a partir de"),
                            text: at.formatTime(at.settings.darkAt) });
            }
        }

        if (s.source === "wallpaper") {
            // A drop-down; each style with the colors it would give this wallpaper
            // (made on demand: the first time, the swatches fill in a moment later)
            Qt.callLater(ColorScheme.ensurePreviews);
            list.push({
                key: "choice:scheme", type: "choice", style: "select", kind: "scheme", icon: "blend",
                title: I18n.t("Estilo do matugen"),
                current: s.scheme,
                options: ColorScheme.schemes.map(v => ({
                    value: v,
                    label: v.replace("scheme-", "").replace("-", " "),   // "scheme-tonal-spot" → "tonal spot"
                    swatch: ColorScheme.schemePreviews[v]?.[s.mode] ?? null
                }))
            });
            const note = ColorScheme.generating ? I18n.t("Gerando cores…")
                : ColorScheme.lastError.includes("not installed") ? I18n.t("Precisa do matugen: sudo pacman -S matugen")
                : ColorScheme.lastError;
            if (note) list.push({ key: "note:matugen", type: "note", title: note });
        }

        // Side by side too, each with its icon and title (like the choices above)
        list.push(
            { key: "radius", type: "radius", half: "left", icon: "square-round-corner", title: I18n.t("Cantos arredondados") },
            { key: "opacity", type: "opacity", half: "right", icon: "square-dashed", title: I18n.t("Transparência") }
        );

        list.push({ key: "label:palettes", type: "label", title: I18n.t("Paletas") });
        for (const name of ColorScheme.palettes) list.push({
            key: "palette:" + name, type: "palette", name,
            active: s.source === "palette" && s.palette === name
        });
        return list;
    }

    // --- Wallpaper ---
    function wallpaperRows(): var {
        const list = [{
            key: "note:folder", type: "note",
            title: `${I18n.t("Pasta")}: ${Preferences.wallpaperDir}`
        }];
        const images = Wallpapers.images;
        if (images.length === 0 && !Wallpapers.loading) {
            list.push({ key: "note:empty", type: "note", title: I18n.t("Nenhuma imagem encontrada em %1", Preferences.wallpaperDir) });
            return list;
        }
        list.push({ key: "label:images", type: "label", title: I18n.t("%1 imagens", images.length) });
        for (const img of images) list.push({
            key: "wallpaper:" + img.path, type: "wallpaper", path: img.path, name: img.name,
            active: ColorScheme.settings.wallpaper === img.path
        });
        return list;
    }

    // --- Fonte ---
    // Every font written in itself; the default first
    function fontRows(): var {
        const fonts = Preferences.fonts().filter(f => f !== Preferences.defaultFont);
        const row = name => ({
            key: "font:" + name, type: "font", name,
            active: Preferences.fontFamily === name,
            isDefault: name === Preferences.defaultFont
        });
        return [
            { key: "note:font", type: "note", title: I18n.t("Vale para a barra e os painéis. Os ícones não mudam.") },
            { key: "label:fontsize", type: "label", title: I18n.t("Tamanho") },
            { key: "fontsize", type: "fontsize" },
            { key: "label:font", type: "label", title: I18n.t("Fonte") },
            row(Preferences.defaultFont),
            { key: "label:fonts", type: "label", title: I18n.t("%1 fontes instaladas", fonts.length) },
            ...fonts.map(row)
        ];
    }

    // --- Clima ---
    // "Porto Alegre, Rio Grande do Sul, Brasil"
    function placeText(p): string {
        return [p.name, p.region, p.country].filter(s => s).join(", ");
    }

    function weatherRows(): var {
        const place = Preferences.weatherPlace;
        const list = [
            { key: "note:weather", type: "note", title: I18n.t("A previsão aparece no painel do relógio (clique no relógio da barra). Vem do Open-Meteo: gratuito, sem conta; só o nome buscado e as coordenadas da cidade saem do computador.") },
            { key: "label:city", type: "label", title: I18n.t("Cidade") },
            {
                key: "input:weathercity", type: "input", kind: "weathercity", icon: "map-pin",
                title: I18n.t("Buscar"),
                value: "",
                placeholder: place ? placeText(place) : I18n.t("nome da cidade"),
                hint: I18n.t("⏎ editar · ⏎ de novo busca")
            }
        ];
        // Search results: pick one
        if (Weather.searching) list.push({ key: "note:searching", type: "note", title: I18n.t("Buscando…") });
        else if (Weather.matches !== null && Weather.matches.length === 0)
            list.push({ key: "note:nomatch", type: "note", title: I18n.t("Nenhuma cidade encontrada") });
        for (const [i, m] of (Weather.matches ?? []).entries()) list.push({
            key: `weatherplace:${i}:${m.lat},${m.lon}`, type: "action", kind: "weatherplace", place: m,
            icon: "map-pin", title: m.name, subtitle: [m.region, m.country].filter(s => s).join(", "),
            hint: ""
        });
        if (place && Weather.matches === null) list.push({
            key: "weathercity:current", type: "action", kind: "weatherclear", icon: "circle-check",
            title: place.name, subtitle: [place.region, place.country].filter(s => s).join(", ") + "   ·   " + I18n.t("⏎ remover"),
            hint: ""
        });
        list.push(
            { key: "label:unit", type: "label", title: I18n.t("Unidade") },
            {
                key: "choice:weatherunit", type: "choice", kind: "weatherunit", icon: "thermometer",
                title: I18n.t("Temperatura"),
                current: Preferences.weatherUnit,
                options: [{ value: "c", label: "°C" }, { value: "f", label: "°F" }]
            }
        );
        return list;
    }

    // --- Idioma e hora ---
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

    // The computer's clock (services/SystemTime.qml). Each change asks for the
    // admin password; so ←/→ don't change these rows (only ⏎ / a click does)
    readonly property var systemKinds: ["ntp", "timezone", "rtc"]
    // Region picked in the first select; its cities fill the second.
    // "" = the current time zone's region
    property string tzRegion: ""
    readonly property string shownRegion: tzRegion || SystemTime.regionOf(SystemTime.timezone)

    // "America/Argentina/Buenos_Aires" → "Argentina / Buenos Aires"
    function zoneLabel(zone: string): string {
        const parts = zone.split("/");
        return (parts.length > 1 ? parts.slice(1) : parts).join(" / ").replace(/_/g, " ");
    }

    // "UTC−03:00", from the local time (= the computer's time zone)
    function utcOffset(): string {
        const off = -new Date(Time.date).getTimezoneOffset();
        const abs = Math.abs(off);
        const pad = n => String(n).padStart(2, "0");
        return `UTC${off < 0 ? "−" : "+"}${pad(Math.floor(abs / 60))}:${pad(abs % 60)}`;
    }

    // How the date is written to edit it: the language's order
    readonly property string timeFormat: Preferences.language === "en" ? "yyyy-MM-dd hh:mm:ss" : "dd/MM/yyyy hh:mm:ss"

    // Typed date/time → "2026-12-02 14:30:00" for timedatectl ("" = not a date).
    // Takes "02/12/2026 14:30[:00]", "2026-12-02 14:30[:00]" or just "14:30[:00]" (today).
    function parseTime(text: string): string {
        const t = text.trim().replace(/\s+/g, " ");
        let y, mo, d, rest;
        let m = t.match(/^(\d{1,2})\/(\d{1,2})\/(\d{4}) (.+)$/);
        if (m) [y, mo, d, rest] = [+m[3], +m[2], +m[1], m[4]];
        else if ((m = t.match(/^(\d{4})-(\d{1,2})-(\d{1,2}) (.+)$/))) [y, mo, d, rest] = [+m[1], +m[2], +m[3], m[4]];
        else {
            const today = new Date(Time.date);
            [y, mo, d, rest] = [today.getFullYear(), today.getMonth() + 1, today.getDate(), t];
        }
        const hm = rest.match(/^(\d{1,2}):(\d{2})(?::(\d{2}))?$/);
        if (!hm) return "";
        const [h, mi, s] = [+hm[1], +hm[2], +(hm[3] ?? 0)];
        const date = new Date(y, mo - 1, d, h, mi, s);
        // (new Date rolls 31/02 over to March: a date that changed wasn't real)
        if (date.getFullYear() !== y || date.getMonth() !== mo - 1 || date.getDate() !== d
            || h > 23 || mi > 59 || s > 59) return "";
        const pad = n => String(n).padStart(2, "0");
        return `${y}-${pad(mo)}-${pad(d)} ${pad(h)}:${pad(mi)}:${pad(s)}`;
    }

    function submitRow(row, text: string): string {
        if (row?.kind === "weathercity") {
            if (!text) return I18n.t("Digite o nome da cidade");
            Weather.findPlaces(text);
            return "";
        }
        if (row?.kind === "settime") {
            const when = parseTime(text);
            if (!when) return I18n.t("Data ou hora inválida");
            SystemTime.setTime(when);
        }
        return "";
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
                title: `${Qt.formatDateTime(Time.date, "hh:mm")} · ${root.zoneLabel(st.timezone)} (${root.utcOffset()}) · ${status}`
            },
            {
                key: "choice:ntp", type: "choice", kind: "ntp", icon: "refresh-cw",
                title: I18n.t("Acertar o relógio"),
                current: st.ntp ? "auto" : "manual",
                options: [
                    { value: "auto", label: I18n.t("Automático") },
                    { value: "manual", label: I18n.t("Manual") }
                ]
            },
            // Manual: the date and time to type in
            ...(st.ntp || !st.loaded ? [] : [{
                key: "input:settime", type: "input", kind: "settime", icon: "clock",
                title: I18n.t("Ajustar"),
                value: Qt.formatDateTime(Time.date, root.timeFormat),
                placeholder: Qt.formatDateTime(Time.date, root.timeFormat),
                hint: I18n.t("⏎ editar · DD/MM/AAAA hh:mm, ou só hh:mm (hoje)")
            }]),
            {
                key: "choice:tzregion", type: "choice", style: "select", kind: "tzregion", icon: "globe",
                title: I18n.t("Região"),
                current: root.shownRegion,
                options: st.regions.filter(r => st.zones[r]).map(r => ({ value: r, label: r }))
            },
            {
                key: "choice:timezone", type: "choice", style: "select", kind: "timezone", icon: "map-pin",
                title: I18n.t("Fuso horário"),
                // Another region picked: no city chosen yet
                current: cities.includes(st.timezone) ? st.timezone : "",
                options: cities.map(z => ({ value: z, label: root.zoneLabel(z) }))
            },
            {
                key: "choice:rtc", type: "choice", kind: "rtc", icon: "cpu",
                title: I18n.t("Relógio da placa-mãe"),
                current: st.localRtc ? "local" : "utc",
                options: [
                    { value: "utc", label: "UTC" },
                    { value: "local", label: I18n.t("Hora local") }
                ]
            },
            {
                key: "note:rtc", type: "note",
                title: I18n.t("Hora local só se o Windows estiver instalado no mesmo computador (ele usa a hora local; o Linux, UTC). Mudar pede a senha de administrador.")
            }
        ];
        if (st.error) list.splice(2, 0, { key: "note:timeerror", type: "note", title: I18n.t("Não foi possível mudar: %1", st.error) });
        if (!st.canNtp) list.splice(list.findIndex(r => r.key === "choice:ntp"), 1);
        return list;
    }

    // ===== Actions =====
    function useRow(row, alt: bool): bool {
        if (!row) return true;
        switch (row.type) {
        case "choice":
            stepChoice(row, alt ? -1 : 1);
            break;
        case "palette":
            ColorScheme.settings.palette = row.name;
            ColorScheme.settings.source = "palette";
            break;
        case "wallpaper":
            // Only the image: if the colors come from the wallpaper, they follow it.
            ColorScheme.settings.wallpaper = row.path;
            break;
        case "font":
            Preferences.setFont(row.name);
            break;
        case "action":
            if (row.kind === "language") Preferences.setLanguage(row.code);
            else if (row.kind === "weatherplace") {
                Preferences.setWeatherPlace(row.place);
                Weather.clearMatches();
            } else if (row.kind === "weatherclear") Preferences.setWeatherPlace(null);
            else if (row.kind === "placement") Placement.edit(row.panel);
            break;
        }
        return true;
    }

    function adjustRow(row, step: int) {
        if (!row) return;
        if (row.type === "choice" && systemKinds.includes(row.kind)) return;   // asks for a password: ⏎ only
        if (row.type === "choice") stepChoice(row, step);
        else if (row.type === "radius") Preferences.setRadius(Preferences.radius + step * 2);
        else if (row.type === "fontsize") Preferences.setFontSize(Preferences.fontSize + step);
        // ⇧→ = MORE transparent (the slider shows transparency, not opacity)
        else if (row.type === "opacity") Preferences.setOpacity(Preferences.opacity - step * 0.05);
        else if (row.type === "time") AutoTheme.changeTime(row.which, step);   // the automatic theme's hours
    }

    // Moves a "choice" row to the previous/next option (wrapping around).
    // ←/→ skip "custom": landing on it would open the editor while just browsing
    function stepChoice(row, step: int) {
        const values = row.options.map(o => o.value).filter(v => v !== "custom" || v === row.current);
        setChoice(row.kind, values[(values.indexOf(row.current) + step + values.length) % values.length]);
    }

    function setChoice(kind: string, value: string) {
        if (kind === "weatherunit") return Preferences.setWeatherUnit(value);
        // Escuro / Claro by hand turn the automatic mode off; Automático turns it on
        if (kind === "mode") return AutoTheme.setMode(value);
        if (kind === "automode") return AutoTheme.setKind(value);
        // The computer's clock
        if (kind === "ntp") return SystemTime.setNtp(value === "auto");
        if (kind === "rtc") return SystemTime.setLocalRtc(value === "local");
        if (kind === "tzregion") {
            tzRegion = value === SystemTime.regionOf(SystemTime.timezone) ? "" : value;
            return;
        }
        if (kind === "timezone") {
            tzRegion = "";
            return SystemTime.setTimezone(value);
        }
        // Picking "Personalizado" (again) opens the editor: drag it there
        if (kind.startsWith("position:") && value === "custom") Placement.edit(kind.slice(9));
        else if (kind.startsWith("position:")) Preferences.setPosition(kind.slice(9), value);
        else ColorScheme.settings[kind] = value;   // kind = "source" | "mode" | "scheme"
    }

    // Read the wallpaper folder when the launcher opens (it may have changed).
    Connections {
        target: Launcher
        function onOpenChanged() {
            if (Launcher.open) {
                Wallpapers.refresh();
                SystemTime.refresh();
                SystemTime.loadZones();
            } else {
                root.tzRegion = "";
                Weather.clearMatches();
            }
        }
    }
}
