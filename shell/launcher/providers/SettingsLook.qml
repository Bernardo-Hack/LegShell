import Quickshell
import QtQuick
import qs.config
import qs.services
import qs.theme

Scope {
    id: root

    required property var provider

    function themeRows(): var {
        const s = ColorScheme.settings;
        return provider.sectioned([
            { name: "colors", icon: "palette", title: I18n.t("Cores"), startOpen: true,
              subtitle: [s.source === "wallpaper" ? I18n.t("do wallpaper") : ColorScheme.paletteLabel(s.palette),
                         AutoTheme.enabled ? I18n.t("Automático") : s.mode === "dark" ? I18n.t("Escuro") : I18n.t("Claro")].join(" · "),
              rows: () => colorRows() },
            { name: "look", icon: "swatch-book", title: I18n.t("Tema"),
              subtitle: [themeLabel(Preferences.theme), I18n.t("%1 px", Preferences.radius),
                         I18n.t("%1% transparente", Math.round((1 - Preferences.opacity) * 100))].join(" · "),
              rows: () => lookRows() },
            { name: "font", icon: "type", title: I18n.t("Fonte"),
              subtitle: `${Preferences.fontFamily} · ${I18n.t("%1 px", Preferences.fontSize)}`,
              rows: () => fontRows() }
        ]);
    }

    function colorRows(): var {
        const s = ColorScheme.settings;
        const list = [
            {
                key: "choice:source", type: "choice", kind: "source", icon: "wand-sparkles", half: "left",
                title: I18n.t("Fonte das cores"),
                current: s.source,
                options: [{ value: "palette", label: I18n.t("Paleta") }, { value: "wallpaper", label: I18n.t("Wallpaper") }]
            },
            {
                key: "choice:mode", type: "choice", kind: "mode", icon: "sun-moon", half: "right", style: "pills",
                title: I18n.t("Modo"),
                current: AutoTheme.enabled ? "auto" : s.mode,
                options: [
                    { value: "dark", label: I18n.t("Escuro") },
                    { value: "light", label: I18n.t("Claro") },
                    { value: "auto", label: I18n.t("Automático") }
                ]
            }
        ];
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
            Qt.callLater(ColorScheme.ensurePreviews);
            list.push({
                key: "choice:scheme", type: "choice", style: "select", kind: "scheme", icon: "blend",
                title: I18n.t("Estilo do matugen"),
                current: s.scheme,
                options: ColorScheme.schemes.map(v => ({
                    value: v,
                    label: v.replace("scheme-", "").replace("-", " "),
                    swatch: ColorScheme.schemePreviews[v]?.[s.mode] ?? null
                }))
            });
            const note = ColorScheme.generating ? I18n.t("Gerando cores…") : ColorScheme.lastError;
            if (note) list.push({ key: "note:matugen", type: "note", title: note });
        } else {
            list.push(...paletteRows());
        }

        return list;
    }

    function lookRows(): var {
        const list = [];
        list.push(
            {
                key: "choice:theme", type: "choice", style: "select", kind: "theme", icon: "swatch-book",
                title: I18n.t("Tema"),
                current: Preferences.theme,
                options: Preferences.allThemes.map(t => ({ value: t.name, label: themeLabel(t.name) }))
                    .concat(Preferences.theme === "custom" ? [{ value: "custom", label: themeLabel("custom") }] : [])
            },
            ...(Preferences.theme === "custom" ? [{
                key: "input:savetheme", type: "input", kind: "savetheme", icon: "save",
                title: I18n.t("Salvar como tema"),
                value: "",
                placeholder: I18n.t("nome do tema"),
                hint: I18n.t("⏎ editar · ⏎ de novo salva")
            }] : Preferences.theme.startsWith("user:") ? [{
                key: "theme:delete", type: "action", kind: "deletetheme", icon: "trash-2",
                title: I18n.t("Apagar este tema"),
                subtitle: themeLabel(Preferences.theme),
                hint: I18n.t("⏎ apagar")
            }] : []),
            ...(Preferences.userThemes.length > 0 ? [{
                key: "theme:export", type: "action", kind: "exportthemes", icon: "upload",
                title: I18n.t("Exportar meus temas"),
                subtitle: ThemeFile.status || I18n.t("%1 tema(s) → %2", Preferences.userThemes.length, ThemeFile.shownPath),
                hint: I18n.t("⏎ exportar")
            }] : []),
            ...(ThemeFile.exists ? [{
                key: "theme:import", type: "action", kind: "importthemes", icon: "download",
                title: I18n.t("Importar temas"),
                subtitle: I18n.t("de %1 · o mesmo nome substitui", ThemeFile.shownPath),
                hint: I18n.t("⏎ importar")
            }] : []),
            { key: "radius", type: "radius", half: "left", icon: "square-round-corner", title: I18n.t("Cantos arredondados") },
            { key: "opacity", type: "opacity", half: "right", icon: "square-dashed", title: I18n.t("Transparência") },
            lookRow("buttons", "rectangle-horizontal", "left", I18n.t("Botões"),
                    { tinted: I18n.t("Suaves"), filled: I18n.t("Preenchidos") }),
            lookRow("density", "unfold-horizontal", "right", I18n.t("Densidade"),
                    { compact: I18n.t("Compacta"), normal: I18n.t("Normal"), spacious: I18n.t("Espaçosa") }),
            pairRow("border", "borderColor", "square", "left", I18n.t("Borda"),
                    { thin: I18n.t("Fina"), bold: I18n.t("Marcada") },
                    { outline: I18n.t("Discreta"), primary: I18n.t("Destaque") }),
            pairRow("texture", "textureStrength", "layers", "right", I18n.t("Textura"),
                    { grain: I18n.t("Granulado"), paper: I18n.t("Papel"), dots: I18n.t("Pontos") },
                    { light: I18n.t("Leve"), medium: I18n.t("Média"), strong: I18n.t("Forte") }),
            lookRow("shadow", "layers-2", "left", I18n.t("Sombra"),
                    { none: I18n.t("Nenhuma"), soft: I18n.t("Suave"), strong: I18n.t("Forte") })
        );
        return list;
    }

    function paletteRows(): var {
        const s = ColorScheme.settings;
        const list = [];
        list.push({
            key: "input:newpalette", type: "input", kind: "newpalette", icon: "plus",
            title: I18n.t("Nova paleta"),
            value: "",
            placeholder: I18n.t("uma cor, ex.: #7c6cff"),
            hint: ""
        });
        const note = PaletteEditor.busy ? I18n.t("Gerando a paleta…") : PaletteEditor.error;
        if (note) list.push({ key: "note:palette", type: "note", title: note });
        for (const name of ColorScheme.palettes) {
            const active = s.source === "palette" && s.palette === name;
            const editable = ColorScheme.isUserPalette(name);
            const open = active && editable && paletteOpen;
            list.push({
                key: "palette:" + name, type: "palette", name, label: ColorScheme.paletteLabel(name),
                active, editable, open
            });
            if (open) list.push(...paletteEditRows());
        }
        return list;
    }

    property bool paletteOpen: false
    property bool openNewPalette: false
    function togglePalette(row) {
        if (row.active) {
            paletteOpen = !paletteOpen;
            return;
        }
        ColorScheme.settings.palette = row.name;
        ColorScheme.settings.source = "palette";
        paletteOpen = true;
    }
    Connections {
        target: PaletteEditor
        function onActiveChanged() {
            if (root.openNewPalette && PaletteEditor.active) {
                root.paletteOpen = true;
                root.openNewPalette = false;
            }
        }
    }

    readonly property var colorTitles: ({
        primary: I18n.t("Primária"), primaryText: I18n.t("Texto na primária"),
        secondary: I18n.t("Secundária"), secondaryText: I18n.t("Texto na secundária"),
        tertiary: I18n.t("Terciária"), tertiaryText: I18n.t("Texto na terciária"),
        error: I18n.t("Erro"), errorText: I18n.t("Texto no erro"),
        surface: I18n.t("Fundo"), surfaceText: I18n.t("Texto"),
        surfaceVariant: I18n.t("Fundo variante"), surfaceVariantText: I18n.t("Texto variante"),
        outline: I18n.t("Contorno"), shadow: I18n.t("Sombra"),
        hover: I18n.t("Realce"), hoverText: I18n.t("Texto no realce")
    })

    function paletteEditRows(): var {
        const label = ColorScheme.paletteLabel(PaletteEditor.active);
        const rows = [
            { key: "label:editpalette", type: "label", title: I18n.t("Editar %1", label) },
            {
                key: "input:palettename", type: "input", kind: "palettename", icon: "pencil", half: "left",
                title: I18n.t("Nome"), value: label, placeholder: I18n.t("nome da paleta")
            },
            {
                key: "input:palettebase", type: "input", kind: "palettebase", half: "right",
                title: I18n.t("Cor-base"), value: PaletteEditor.base, placeholder: "#7c6cff",
                swatch: PaletteEditor.base || "", hint: I18n.t("Trocar refaz todas as cores")
            },
            {
                key: "note:palettemode", type: "note",
                title: ColorScheme.settings.mode === "dark"
                    ? I18n.t("Cores do modo escuro (troque o modo para editar as do claro)")
                    : I18n.t("Cores do modo claro (troque o modo para editar as do escuro)")
            }
        ];
        ColorScheme.names.forEach((name, i) => rows.push({
            key: "input:palettecolor:" + name, type: "input", kind: "palettecolor", color: name,
            half: i % 2 === 0 ? "left" : "right",
            title: colorTitles[name], value: ColorScheme.colors[name], swatch: ColorScheme.colors[name],
            placeholder: "#rrggbb"
        }));
        rows.push({
            key: "palette:delete", type: "action", kind: "deletepalette", icon: "trash-2",
            title: I18n.t("Apagar esta paleta"), subtitle: label, hint: I18n.t("⏎ apagar")
        });
        return rows;
    }

    function themeLabel(name: string): string {
        return ({
            default: I18n.t("Padrão"), glass: I18n.t("Vidro"), soft: I18n.t("Suave"),
            solid: I18n.t("Sólido"), square: I18n.t("Quadrado"), grain: I18n.t("Granulado"),
            paper: I18n.t("Papel"), custom: I18n.t("Personalizado")
        })[name] ?? (name.startsWith("user:") ? name.slice(5) : name);
    }

    function lookRow(key: string, icon: string, half: string, title: string, labels: var): var {
        const row = {
            key: "choice:look:" + key, type: "choice", kind: "look:" + key, icon, title,
            current: Preferences[key],
            options: Preferences.lookOptions[key].map(v => ({ value: v, label: labels[v] }))
        };
        if (half) row.half = half;
        return row;
    }

    function pairRow(key: string, detail: string, icon: string, half: string, title: string, labels: var, details: var): var {
        const main = Preferences[key];
        const options = [{ value: "none", label: I18n.t("Nenhuma") }];
        for (const m of Preferences.lookOptions[key].filter(v => v !== "none"))
            for (const d of Preferences.lookOptions[detail])
                options.push({ value: `${m}:${d}`, label: `${labels[m]} · ${details[d].toLowerCase()}` });
        return {
            key: "choice:look:" + key, type: "choice", style: "select", kind: "lookpair:" + key + ":" + detail,
            icon, title, half, options,
            current: main === "none" ? "none" : `${main}:${Preferences[detail]}`
        };
    }

    function fontRows(): var {
        const fonts = Preferences.fonts().filter(f => f !== Preferences.defaultFont);
        const row = name => ({
            key: "font:" + name, type: "font", name,
            active: Preferences.fontFamily === name,
            isDefault: name === Preferences.defaultFont
        });
        return [
            { key: "fontsize", type: "fontsize", icon: "type", title: I18n.t("Tamanho") },
            row(Preferences.defaultFont),
            { key: "label:fonts", type: "label", title: I18n.t("%1 fontes instaladas", fonts.length) },
            ...fonts.map(row)
        ];
    }

    function useRow(row, alt: bool): bool {
        switch (row.type) {
        case "opacity":
            Preferences.setBlur(!Preferences.blur);
            return true;
        case "palette":
            if (row.active && row.editable) paletteOpen = !paletteOpen;
            else {
                ColorScheme.settings.palette = row.name;
                ColorScheme.settings.source = "palette";
                paletteOpen = false;
            }
            return true;
        case "font":
            Preferences.setFont(row.name);
            return true;
        case "action":
            if (row.kind === "deletetheme") Preferences.deleteTheme(Preferences.theme);
            else if (row.kind === "exportthemes") ThemeFile.exportThemes();
            else if (row.kind === "deletepalette") PaletteEditor.remove();
            else if (row.kind === "importthemes") ThemeFile.importThemes();
            else return false;
            return true;
        }
        return false;
    }

    function adjustRow(row, step: int) {
        if (row.type === "radius") Preferences.setRadius(Preferences.radius + step * 2);
        else if (row.type === "fontsize") Preferences.setFontSize(Preferences.fontSize + step);
        else if (row.type === "opacity") Preferences.setOpacity(Preferences.opacity - step * 0.05);
        else if (row.type === "time") AutoTheme.changeTime(row.which, step);
    }

    function setChoice(kind: string, value: string): bool {
        if (kind === "mode") AutoTheme.setMode(value);
        else if (kind === "automode") AutoTheme.setKind(value);
        else if (kind === "theme") { if (value !== "custom") Preferences.setTheme(value); }
        else if (kind === "source" || kind === "scheme") ColorScheme.settings[kind] = value;
        else if (kind.startsWith("look:")) Preferences.setLookValue(kind.slice(5), value);
        else if (kind.startsWith("lookpair:")) {
            const [, key, detail] = kind.split(":");
            const [main, sub] = value.split(":");
            if (Preferences.lookOptions[key].includes(main))
                Preferences.setLook(sub && Preferences.lookOptions[detail].includes(sub) ? { [key]: main, [detail]: sub } : { [key]: main });
        } else return false;
        return true;
    }

    function submitRow(row, text: string): var {
        switch (row?.kind) {
        case "newpalette":
            if (!ColorScheme.validColor(text)) return I18n.t("Cor inválida (use #rrggbb)");
            openNewPalette = true;
            PaletteEditor.create(text);
            return "";
        case "palettebase":
            if (!ColorScheme.validColor(text)) return I18n.t("Cor inválida (use #rrggbb)");
            PaletteEditor.setBase(text);
            return "";
        case "palettecolor": return PaletteEditor.setColor(row.color, text);
        case "palettename": return PaletteEditor.rename(text);
        case "savetheme":
            if (!text.trim()) return I18n.t("Digite um nome para o tema");
            Preferences.saveTheme(text);
            return "";
        }
        return null;
    }

    Connections {
        target: Launcher
        function onOpenChanged() {
            if (Launcher.open) Preferences.forgetFonts();
            else root.paletteOpen = false;
        }
    }
}
