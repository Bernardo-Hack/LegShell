import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.launcher
import qs.services
import qs.theme
import "../../config/TimeUtil.js" as TimeUtil

PagedProvider {
    id: root

    key: "settings"
    name: I18n.t("Configurações")
    icon: "settings"
    shortcut: "Super+Z"
    tab: "system"
    maxInAll: 3
    allNeedsQuery: true

    function search(text: string): var {
        const query = normalize(text.trim());
        const scheme = ColorScheme.settings;
        const categories = [
            {
                key: "settings:appearance",
                kind: "appearance",
                title: I18n.t("Aparência"),
                subtitle: [
                    scheme.source === "wallpaper" ? I18n.t("Wallpaper") : ColorScheme.paletteLabel(scheme.palette),
                    AutoTheme.enabled ? I18n.t("Automático") : scheme.mode === "dark" ? I18n.t("Escuro") : I18n.t("Claro"),
                    I18n.t("Tema") + " " + themeLabel(Preferences.theme).toLowerCase()
                ].join(" · "),
                icon: "palette",
                words: "aparencia tema theme cores paleta colors escuro claro dark light automatico auto matugen "
                    + "cantos arredondados raio radius corners transparencia transparency blur desfoque vidro glass exportar importar export import arquivo file "
                    + "padrao default suave soft solido solid quadrado square borda border textura texture granulado grain "
                    + "papel paper pontos dots densidade density compacta compact espacosa spacious sombra shadow botoes buttons preenchidos filled "
                    + "salvar save meus temas nova paleta new palette criar create editar edit cor color "
                    + "fonte font letra tipografia typography texto text tamanho size "
                    + Preferences.userThemes.map(t => t.label).join(" ") + " " + ColorScheme.palettes.map(ColorScheme.paletteLabel).join(" ")
            },
            {
                key: "settings:panels",
                kind: "panels",
                title: I18n.t("Painéis"),
                subtitle: [I18n.t("Barra") + " " + barScreensText(), Preferences.dockEnabled
                    ? I18n.t("dock %1", dockLabel("position", Preferences.dockPosition).toLowerCase())
                    : I18n.t("sem dock")].join(" · "),
                icon: "panel-top",
                words: "paineis panels barra bar topbar painel panel monitor monitores tela telas screens widgets itens icones mostrar ocultar esconder show hide posicao cima baixo position top bottom estilo style apps lateral esquerda direita left right merged "
                    + "dock doca aplicativos fixados fixar pinned pin icons auto hide barra de tarefas taskbar "
                    + "lugar notificacoes notifications osd volume brilho brightness canto topo base launcher tamanho largura altura size"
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
            },
            {
                key: "settings:apps",
                kind: "apps",
                title: I18n.t("Aplicativos"),
                subtitle: I18n.t("Terminal") + ": " + Run.terminalName + (Run.pickedTerminal ? "" : " " + I18n.t("(automático)")),
                icon: "square-terminal",
                words: "aplicativos apps programas terminal kitty alacritty foot ghostty wezterm konsole xterm uwsm tema cores gtk qt kde btop vscodium zsh p10k powerlevel10k"
            },
            {
                key: "settings:about",
                kind: "about",
                title: I18n.t("LegShell"),
                subtitle: aboutSummary(),
                icon: "package",
                words: "legshell sobre about versao version atualizar atualizacao update changelog novidades news git"
            }
        ];

        return categories
            .filter(c => !query || normalize([c.title, c.subtitle, c.words].join(" ")).includes(query))
            .map(c => Object.assign(c, { provider: root }));
    }

    function rows(kind: string): var {
        switch (kind) {
        case "appearance": return themeRows();
        case "panels":
        case "bar":
        case "position": return panelsRows();
        case "wallpaper": return wallpaperRows();
        case "font": return themeRows();
        case "weather": return weatherRows();
        case "language": return languageRows();
        case "apps": return appsRows();
        case "about": return aboutRows();
        }
        return [];
    }

    readonly property var barWidgetInfo: ({
        stats: { label: I18n.t("Uso do sistema"), icon: "cpu" },
        workspaces: { label: I18n.t("Áreas de trabalho"), icon: "layers" },
        window: { label: I18n.t("Janela ativa"), icon: "app-window" },
        date: { label: I18n.t("Data"), icon: "calendar" },
        launcher: { label: I18n.t("Launcher"), icon: "layout-grid" },
        clock: { label: I18n.t("Relógio"), icon: "clock" },
        privacy: { label: I18n.t("Privacidade"), icon: "eye" },
        media: { label: I18n.t("Mídia"), icon: "music" },
        tray: { label: I18n.t("Bandeja"), icon: "package" },
        keepawake: { label: I18n.t("Manter acordado"), icon: "coffee" },
        notifications: { label: I18n.t("Notificações"), icon: "bell" },
        network: { label: I18n.t("Rede"), icon: "wifi" },
        volume: { label: I18n.t("Volume"), icon: "volume-2" },
        power: { label: I18n.t("Energia"), icon: "power" }
    })
    readonly property var barSectionInfo: ({
        left: { title: I18n.t("Esquerda"), icon: "align-left" },
        center: { title: I18n.t("Centro"), icon: "align-center" },
        right: { title: I18n.t("Direita"), icon: "align-right" }
    })

    property string heldWidget: ""
    holding: heldWidget !== ""
    property string draggedWidget: ""
    property var dropTarget: null

    function moveHeld(row, dx: int, dy: int) {
        const names = Preferences.barSectionsOf(shownBarScreen);
        const layout = Preferences.barLayoutOf(shownBarScreen);
        let si = names.findIndex(sec => layout[sec].includes(heldWidget));
        if (si < 0) return;
        let index = layout[names[si]].indexOf(heldWidget);
        const count = layout[names[si]].length;
        if (dy !== 0 || index + dx < 0 || index + dx >= count) {
            const step = dy !== 0 ? dy : dx;
            if (si + step < 0 || si + step >= names.length) return;
            si += step;
            const other = layout[names[si]].length;
            index = dy !== 0 ? Math.min(index, other) : step > 0 ? 0 : other;
        } else {
            index += dx;
        }
        Preferences.moveBarWidget(shownBarScreen, heldWidget, names[si], index);
        focusRow = pageRows.findIndex(r => r.key === "barorder:" + names[si]);
        focusOption = index;
    }

    property string barScreen: ""
    readonly property string shownBarScreen: Quickshell.screens.some(s => s.name === barScreen) ? barScreen
        : (Screens.focused?.name ?? "")

    function screenLabel(screen): string {
        return screen.name + (screen === Screens.focused ? " " + I18n.t("(atual)") : "");
    }

    function barScreensText(): string {
        const all = Quickshell.screens;
        const shown = all.filter(s => Preferences.barShown(s.name)).length;
        return shown === all.length ? I18n.t("em todos os monitores")
            : I18n.t("em %1 de %2 monitores", shown, all.length);
    }

    function barRows(): var {
        const screens = Quickshell.screens;
        const name = shownBarScreen;
        const list = [{ key: "label:barscreens", type: "label", title: I18n.t("Monitor") }];
        if (screens.length > 1) list.push({
            key: "choice:barwidgetscreen", type: "choice", kind: "barwidgetscreen", icon: "monitor",
            title: I18n.t("Editando"),
            current: name,
            options: screens.map(s => ({ value: s.name, label: screenLabel(s) }))
        });
        const shown = Preferences.barShown(name);
        const style = Preferences.barStyleOf(name);
        list.push({
            key: "choice:barstyle", type: "choice", kind: "barstyle", icon: "dock",
            title: I18n.t("Estilo"),
            current: style,
            options: [{ value: "classic", label: I18n.t("Só widgets") }, { value: "merged", label: I18n.t("Widgets + apps") }]
        });
        list.push({
            key: "barscreen:toggle", type: "action", kind: "barscreentoggle",
            icon: shown ? "panel-top" : "panel-top-close", muted: true,
            title: I18n.t("Barra habilitada"),
            subtitle: "", hint: "", toggle: shown
        });
        const position = Preferences.barPositionOf(name);
        list.push({
            key: "choice:barposition", type: "choice", kind: "barposition",
            icon: ({ bottom: "panel-bottom", left: "panel-left", right: "panel-right" })[position] ?? "panel-top",
            title: I18n.t("Posição"),
            current: position,
            options: Preferences.barPositionsOf(name).map(v => ({ value: v, label: positionLabel("bar", v) }))
        });
        list.slice(1).forEach((r, i) => r.half = i % 2 === 0 ? "left" : "right");

        list.push({ key: "label:barwidgets", type: "label", title: I18n.t("Widgets") });
        const layout = Preferences.barLayoutOf(name);
        const sections = Preferences.barSectionsOf(name);
        for (const [i, sec] of sections.entries()) list.push({
            key: "barorder:" + sec, type: "barorder", section: sec, optionCursor: true,
            third: sections.length === 3,
            half: sections.length === 2 ? (i === 0 ? "left" : "right") : undefined,
            icon: barSectionInfo[sec].icon,
            title: style === "merged" ? (sec === "left" ? I18n.t("Início") : I18n.t("Fim")) : barSectionInfo[sec].title,
            options: layout[sec].map(w => ({
                value: w, label: barWidgetInfo[w].label, icon: barWidgetInfo[w].icon,
                on: Preferences.barWidget(name, w)
            }))
        });
        if (!Preferences.barLayoutIsDefault(name)) list.push({
            key: "barlayout:reset", type: "action", kind: "barlayoutreset", icon: "rotate-ccw", muted: true,
            title: I18n.t("Restaurar a ordem padrão"), subtitle: "", hint: I18n.t("⏎ restaurar")
        });
        if (screens.length > 1) list.push({
            key: "barlayout:copy", type: "action", kind: "barlayoutcopy", icon: "copy", muted: true,
            title: I18n.t("Usar estes widgets nos outros monitores"),
            subtitle: "",
            hint: I18n.t("⏎ copiar")
        });
        return list;
    }

    property var openSections: ({ colors: true })
    function toggleSection(name: string, isOpen: bool) {
        const open = Object.assign({}, openSections);
        open[name] = !(isOpen ?? openSections[name] === true);
        openSections = open;
    }

    function panelsRows(): var {
        const sections = [
            { name: "bar", icon: "panel-top", title: I18n.t("Barra"), subtitle: barScreensText(),
              rows: () => barRows() },
            { name: "dock", icon: "dock", title: I18n.t("Dock"), subtitle: dockSummary(),
              rows: () => dockRows() },
            { name: "notifications", icon: "bell", title: I18n.t("Notificações"),
              subtitle: positionLabel("notifications", Preferences.notificationPosition),
              rows: () => [
                  Object.assign(positionSelect("notifications", "move", I18n.t("Posição"), Preferences.notificationPosition), { half: "left" }),
                  placementRow("notifications", "right", I18n.t("Posição personalizada…"), "")
              ] },
            { name: "osd", icon: "message-circle-code", title: I18n.t("OSD"),
              subtitle: positionLabel("osd", Preferences.osdPosition),
              rows: () => [
                  Object.assign(positionSelect("osd", "move", I18n.t("Posição"), Preferences.osdPosition), { half: "left" }),
                  placementRow("osd", "right", I18n.t("Posição personalizada…"), "")
              ] },
            { name: "launcher", icon: "layout-grid", title: I18n.t("Launcher"),
              subtitle: positionLabel("launcher", Preferences.launcherPosition) + " · " + launcherSizeText(),
              rows: () => [
                  Object.assign(positionSelect("launcher", "move", I18n.t("Posição"), Preferences.launcherPosition), { half: "left" }),
                  placementRow("launcher", "right", I18n.t("Tamanho e posição…"), launcherSizeText())
              ] }
        ];
        return sectioned(sections);
    }

    function sectioned(sections: var): var {
        const list = [];
        for (const sec of sections) {
            const open = openSections[sec.name] ?? sec.startOpen ?? false;
            list.push({
                key: "section:" + sec.name, type: "section", section: sec.name,
                icon: sec.icon, title: sec.title, subtitle: sec.subtitle, open
            });
            if (open) list.push(...sec.rows());
        }
        return list;
    }

    function placementRow(panel: string, half: string, title: string, subtitle: string): var {
        return {
            key: "placement:" + panel, type: "action", kind: "placement", panel, half,
            icon: "scaling", muted: true, title, subtitle,
            hint: I18n.t("⏎ ajustar")
        };
    }

    function dockSummary(): string {
        if (!Preferences.dockEnabled) return I18n.t("Desligada");
        return [I18n.t("em todos os monitores"), dockLabel("position", Preferences.dockPosition),
                dockLabel("size", Preferences.dockSize)].join(" · ").toLowerCase();
    }

    function positionSelect(panel: string, icon: string, title: string, current: string): var {
        return {
            key: "position:" + panel, type: "choice", style: "select", kind: "position:" + panel,
            icon, title, current,
            options: Preferences.positionOptions[panel].map(v => ({ value: v, label: positionLabel(panel, v) }))
        };
    }

    function dockRows(): var {
        const choice = (key, icon, title, style) => ({
            key: "choice:dock" + key, type: "choice", kind: "dock" + key, icon, title, style: style ?? "",
            current: ({ position: Preferences.dockPosition, hide: Preferences.dockHide, size: Preferences.dockSize })[key],
            options: Preferences.dockOptions[key].map(v => ({ value: v, label: dockLabel(key, v) }))
        });
        const list = [{
            key: "choice:dockenabled", type: "choice", kind: "dockenabled", icon: "dock",
            title: I18n.t("Dock"),
            current: Preferences.dockEnabled ? "on" : "off",
            options: [{ value: "on", label: I18n.t("Ligada") }, { value: "off", label: I18n.t("Desligada") }]
        }];
        const merged = Quickshell.screens.some(s => Preferences.barHasApps(s.name));
        if (!Preferences.dockEnabled && merged) list.push(choice("size", "scaling", I18n.t("Tamanho dos ícones")));
        if (Preferences.dockEnabled) list.push(
            choice("position", "panel-bottom", I18n.t("Posição")),
            choice("hide", "eye-off", I18n.t("Esconder"), "select"),
            choice("size", "scaling", I18n.t("Tamanho dos ícones"))
        );
        list.forEach((r, i) => r.half = i % 2 === 0 ? "left" : "right");
        return list;
    }

    function dockLabel(key: string, value: string): string {
        return ({
            position: { bottom: I18n.t("Embaixo"), left: I18n.t("À esquerda"), right: I18n.t("À direita") },
            hide: { windows: I18n.t("Quando uma janela encosta"), always: I18n.t("Sempre"), never: I18n.t("Nunca") },
            size: { small: I18n.t("Pequeno"), medium: I18n.t("Médio"), large: I18n.t("Grande") }
        })[key]?.[value] ?? value;
    }

    function launcherSizeText(): string {
        const w = Preferences.launcherWidth || Launcher.defaultWidth;
        const h = Preferences.launcherHeight || Launcher.defaultHeight;
        const isDefault = !Preferences.launcherWidth && !Preferences.launcherHeight;
        return `${w} × ${h}` + (isDefault ? " " + I18n.t("(padrão)") : "")
            + "   ·   " + I18n.t("lista") + " " + Preferences.launcherList + "%";
    }

    function positionLabel(panel: string, value: string): string {
        return ({
            "top": panel === "launcher" ? I18n.t("Em cima, no centro") : I18n.t("Em cima"),
            "bottom": I18n.t("Embaixo"),
            "left": I18n.t("À esquerda"),
            "right": I18n.t("À direita"),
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

    function customLabel(panel: string): string {
        const c = Preferences.customPosition(panel);
        return c ? I18n.t("Personalizado (%1, %2)", c.x, c.y) : I18n.t("Personalizado…");
    }

    function themeRows(): var {
        const s = ColorScheme.settings;
        return sectioned([
            { name: "colors", icon: "palette", title: I18n.t("Cores"),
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

    // The palettes (source "palette" only): new one, the list, and yours being edited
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

    // A choice row for one of the look's text values (Preferences.lookOptions)
    function lookRow(key: string, icon: string, half: string, title: string, labels: var): var {
        const row = {
            key: "choice:look:" + key, type: "choice", kind: "look:" + key, icon, title,
            current: Preferences[key],
            options: Preferences.lookOptions[key].map(v => ({ value: v, label: labels[v] }))
        };
        if (half) row.half = half;
        return row;
    }

    // Two look keys in one select: the border's thickness and color, the
    // texture and its strength. "none" alone, then "<main>:<detail>"
    // ("thin:primary", "grain:medium"); none has no detail.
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

    property var openFolders: ({})
    function wallpaperRows(): var {
        const list = [];
        const folders = Wallpapers.folders;
        const anyOpen = folders.some(f => openFolders[f.dir] ?? f.images.some(img => img.path === ColorScheme.settings.wallpaper));
        folders.forEach((f, n) => {
            const active = f.images.find(img => img.path === ColorScheme.settings.wallpaper);
            const open = openFolders[f.dir] ?? (active !== undefined || (!anyOpen && n === 0));
            list.push({
                key: "folder:" + f.dir, type: "section", kind: "wallpaperFolder", dir: f.dir,
                icon: "folder", title: f.dir.replace(Quickshell.env("HOME"), "~"), open,
                subtitle: [I18n.t("%1 imagens", f.images.length), active ? I18n.t("em uso: %1", active.name) : ""].filter(t => t).join(" · "),
                trash: { label: I18n.t("Remover"), tip: I18n.t("Remover esta pasta (só da lista: as imagens continuam no disco)") }
            });
            if (!open) return;
            if (f.images.length === 0 && !Wallpapers.loading) list.push({
                key: "folder:" + f.dir + ":empty", type: "note", title: I18n.t("Nenhuma imagem encontrada nesta pasta")
            });
            for (const img of f.images) list.push({
                key: "wallpaper:" + img.path, type: "wallpaper", path: img.path, name: img.name, third: true,
                active: ColorScheme.settings.wallpaper === img.path
            });
        });
        list.push({
            key: "input:wallpaperdir", type: "input", kind: "wallpaperdir", icon: "folder-plus",
            title: I18n.t("Adicionar uma pasta"), value: "", placeholder: I18n.t("caminho de uma pasta com imagens"),
            completes: true,
            hint: dirChoices || I18n.t("⏎ editar · ⏎ de novo adiciona · Tab completa o caminho")
        });
        return list;
    }

    function aboutSummary(): string {
        if (!Updates.isClone) return Updates.version ? I18n.t("versão %1", Updates.version) : "";
        return [Updates.version ? I18n.t("versão %1", Updates.version) : "", Updates.commit,
                Updates.behind > 0 ? I18n.t("atualização disponível") : ""].filter(t => t).join(" · ");
    }

    function updateRow(): var {
        const u = Updates;
        const row = { key: "about:update", type: "action", kind: "update", half: "left", icon: "refresh-cw", hint: "" };
        if (!u.isClone) return Object.assign(row, {
            title: I18n.t("Atualizar à mão"), subtitle: I18n.t("não é um clone do git: baixe de novo e rode install.sh"), muted: true
        });
        if (u.checking) return Object.assign(row, { title: I18n.t("Procurando atualizações…"), subtitle: "" });
        if (u.behind > 0) return Object.assign(row, {
            icon: "download", title: I18n.t("Atualizar"),
            subtitle: (u.behind === 1 ? I18n.t("1 novidade") : I18n.t("%1 novidades", u.behind)) + " · " + I18n.t("abre o update.sh no terminal"),
            hint: I18n.t("⏎ atualizar")
        });
        const when = u.checked ? I18n.t("verificado às %1", Qt.formatDateTime(u.checkedAt, "hh:mm")) : "";
        return Object.assign(row, {
            icon: u.error ? "refresh-cw" : "circle-check",
            title: !u.checked ? I18n.t("Procurar atualizações") : u.error ? I18n.t("Não deu para verificar") : I18n.t("Está atualizado"),
            subtitle: u.error || [when, u.ahead > 0 ? I18n.t("%1 commit(s) seus ainda não enviados", u.ahead) : ""].filter(t => t).join(" · "),
            hint: I18n.t("⏎ verificar de novo")
        });
    }

    // Beside the LegShell page's title: the version and the commit
    function pageNote(kind: string): string {
        if (kind !== "about") return "";
        const u = Updates;
        return [u.version,
                u.commit ? I18n.t("commit %1", u.commit) : "",
                u.commitDate ? Qt.formatDateTime(new Date(u.commitDate), "dd/MM/yyyy") : "",
                u.branch,
                u.localChanges > 0 ? I18n.t("%1 arquivo(s) mudados aqui", u.localChanges) : ""].filter(t => t).join(" · ");
    }

    function aboutRows(): var {
        const u = Updates;
        const list = [
            updateRow(),
            {
                key: "about:autocheck", type: "action", kind: "updatecheck", icon: "bell", half: "right", muted: true,
                title: I18n.t("Procurar sozinho"),
                subtitle: I18n.t("ao iniciar e a cada 6 h"),
                hint: "", toggle: Preferences.updateCheck
            }
        ];
        const sections = [];
        if (u.incoming.length > 0) sections.push({
            name: "about:incoming", icon: "sparkles", title: I18n.t("O que vem na atualização"), startOpen: true,
            subtitle: u.behind === 1 ? I18n.t("1 novidade") : I18n.t("%1 novidades", u.behind),
            rows: () => [{ key: "about:incoming:list", type: "markdown",
                           text: u.incoming.map(s => "- " + s).join("\n") + (u.behind > u.incoming.length ? "\n- …" : "") }]
        });
        u.changelog.forEach((e, i) => {
            if (!e.version && e.body.trim() === "") return;
            sections.push({
                name: "about:log:" + e.title, icon: e.version ? "history" : "scroll-text",
                title: e.version ? e.title : I18n.t("Ainda não lançado"),
                subtitle: e.version ? "" : I18n.t("o que mudou desde a %1", u.version),
                startOpen: i === 0,
                rows: () => [{ key: "about:log:" + e.title + ":body", type: "markdown", text: e.body.trim() }]
            });
        });
        if (sections.length > 0) list.push({ key: "label:changelog", type: "label", title: I18n.t("Changelog") });
        return list.concat(sectioned(sections));
    }

    readonly property bool updatesKnown: Updates.isClone

    property string dirChoices: ""
    property var dirAsk: null

    function completeRow(row, text: string) {
        if (row?.kind !== "wallpaperdir") return;
        const home = Quickshell.env("HOME");
        const typed = text.trim() || "~/";
        const full = typed === "~" ? home + "/" : typed.startsWith("~/") ? home + typed.slice(1) : typed;
        if (!full.startsWith("/")) return;
        const cut = full.lastIndexOf("/") + 1;
        dirAsk = { key: row.key, tilde: typed.startsWith("~"), dir: full.slice(0, cut), base: full.slice(cut) };
        dirLister.command = ["find", dirAsk.dir, "-mindepth", "1", "-maxdepth", "1", "-type", "d"];
        dirLister.running = true;
    }

    Process {
        id: dirLister
        stdout: StdioCollector {
            onStreamFinished: {
                const ask = root.dirAsk;
                if (!ask) return;
                const names = text.split("\n").filter(l => l).map(l => l.slice(ask.dir.length))
                    .filter(n => n.startsWith(ask.base) && (ask.base.startsWith(".") || !n.startsWith(".")))
                    .sort((a, b) => a.localeCompare(b));
                if (names.length === 0) {
                    root.dirChoices = I18n.t("Nenhuma pasta começa assim");
                    return;
                }
                let common = names[0];
                for (const n of names) while (!n.startsWith(common)) common = common.slice(0, -1);
                let path = ask.dir + common + (names.length === 1 ? "/" : "");
                const home = Quickshell.env("HOME");
                if (ask.tilde && path.startsWith(home)) path = "~" + path.slice(home.length);
                root.dirChoices = names.length === 1 ? "" : names.slice(0, 8).join("   ") + (names.length > 8 ? "   …" : "");
                root.completed(ask.key, path);
            }
        }
    }

    function forgetRow(row): bool {
        if (row?.kind !== "wallpaperFolder") return false;
        Preferences.removeWallpaperDir(row.dir);
        return true;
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

    function appsRows(): var {
        const auto = Run.envTerminal.split("/").pop() && Run.installed.includes(Run.envTerminal.split("/").pop())
            ? Run.envTerminal.split("/").pop() : (Run.installed[0] ?? "");
        return [
            {
                key: "choice:terminal", type: "choice", style: "select", kind: "terminal", icon: "square-terminal",
                title: I18n.t("Terminal"),
                current: Run.pickedTerminal,
                options: [{ value: "", label: I18n.t("Automático (%1)", auto || "—") }]
                    .concat(Run.installed.map(t => ({ value: t, label: t })))
            },
            {
                key: "note:uwsm", type: "note",
                title: Run.hasUwsm ? I18n.t("Os apps abrem pelo uwsm (cada um no seu escopo do systemd).")
                                   : I18n.t("uwsm não encontrado: os apps abrem direto.")
            }
        ].concat(sectioned([{
            name: "appthemes", icon: "palette", title: I18n.t("Tema dos apps"),
            subtitle: I18n.t("%1 de %2 seguem a shell",
                Preferences.appThemeNames.filter(a => Preferences.appThemeOn(a)).length, Preferences.appThemeNames.length),
            rows: () => [appThemeRow("system", undefined)].concat(
                ["gtk", "qt", "kde", "kitty", "alacritty", "btop", "vscode", "zsh"]
                    .map((app, i) => appThemeRow(app, i % 2 === 0 ? "left" : "right")))
        }]));
    }

    readonly property var appThemeInfo: ({
        system: { icon: "sun-moon", title: I18n.t("Claro / escuro do sistema"), live: I18n.t("gsettings · apps GTK, navegadores e portais seguem") },
        gtk: { icon: "layers", title: "GTK 3 / 4", live: I18n.t("ao reabrir · adw-gtk3"), unset: I18n.t("falta o @import no gtk.css") },
        qt: { icon: "app-window", title: "Qt (qt6ct)", live: I18n.t("ao reabrir"), unset: I18n.t("falta o color_scheme_path no qt6ct.conf") },
        kde: { icon: "monitor", title: I18n.t("Apps do KDE"), live: I18n.t("kdeglobals · ao reabrir") },
        kitty: { icon: "square-terminal", title: "kitty", live: I18n.t("ao vivo"), unset: I18n.t("falta o include no kitty.conf") },
        alacritty: { icon: "square-terminal", title: "Alacritty", live: I18n.t("ao vivo"), unset: I18n.t("falta o import no alacritty.toml") },
        btop: { icon: "cpu", title: "btop", live: I18n.t("ao reabrir"), unset: I18n.t("falta o color_theme no btop.conf") },
        vscode: { icon: "code-xml", title: "VSCodium", live: I18n.t("ao vivo · extensão Matugen Theme"), unset: I18n.t("falta a extensão Matugen Theme") },
        zsh: { icon: "terminal", title: "zsh (Powerlevel10k)", live: I18n.t("no próximo prompt"), unset: I18n.t("falta a linha no ~/.zshrc") }
    })

    function appThemeRow(app: string, half: var): var {
        const info = appThemeInfo[app];
        const on = Preferences.appThemeOn(app);
        const state = AppThemes.setup[app] ?? "ok";
        return {
            key: "apptheme:" + app, type: "action", kind: "apptheme", app, half, muted: true,
            icon: info.icon, title: info.title,
            subtitle: !on ? (app === "kde" ? I18n.t("desligado · mantém as últimas cores") : I18n.t("desligado · cores do próprio app"))
                : state === "missing" ? I18n.t("não instalado")
                : state === "unset" ? info.unset
                : info.live,
            hint: "", toggle: on
        };
    }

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

    function submitRow(row, text: string): string {
        if (row?.kind === "wallpaperdir") {
            dirChoices = "";
            const problem = Preferences.addWallpaperDir(text);
            if (problem) return problem;
            const open = Object.assign({}, openFolders);
            open[Preferences.folderPath(text)] = true;
            openFolders = open;
            return "";
        }
        if (row?.kind === "weathercity") {
            if (!text) return I18n.t("Digite o nome da cidade");
            Weather.findPlaces(text);
            return "";
        }
        if (row?.kind === "newpalette") {
            if (!ColorScheme.validColor(text)) return I18n.t("Cor inválida (use #rrggbb)");
            openNewPalette = true;
            PaletteEditor.create(text);
            return "";
        }
        if (row?.kind === "palettebase") {
            if (!ColorScheme.validColor(text)) return I18n.t("Cor inválida (use #rrggbb)");
            PaletteEditor.setBase(text);
            return "";
        }
        if (row?.kind === "palettecolor") return PaletteEditor.setColor(row.color, text);
        if (row?.kind === "palettename") return PaletteEditor.rename(text);
        if (row?.kind === "savetheme") {
            if (!text.trim()) return I18n.t("Digite um nome para o tema");
            Preferences.saveTheme(text);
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
        if (!row) return true;
        switch (row.type) {
        case "section":
            if (row.kind === "wallpaperFolder") {
                const open = Object.assign({}, openFolders);
                open[row.dir] = !row.open;
                openFolders = open;
            } else {
                toggleSection(row.section, row.open);
            }
            break;
        case "opacity":
            Preferences.setBlur(!Preferences.blur);
            break;
        case "palette":
            if (row.active && row.editable) paletteOpen = !paletteOpen;
            else {
                ColorScheme.settings.palette = row.name;
                ColorScheme.settings.source = "palette";
                paletteOpen = false;
            }
            break;
        case "wallpaper":
            ColorScheme.settings.wallpaper = row.path;
            break;
        case "font":
            Preferences.setFont(row.name);
            break;
        case "barorder": {
            const widget = row.options[focusOption]?.value;
            if (heldWidget) heldWidget = "";
            else if (widget && alt) heldWidget = widget;
            else if (widget) Preferences.setBarWidget(shownBarScreen, widget, !Preferences.barWidget(shownBarScreen, widget));
            break;
        }
        case "action":
            if (row.kind === "barlayoutreset") Preferences.resetBarLayout(shownBarScreen);
            else if (row.kind === "barlayoutcopy") Preferences.copyBarLayout(shownBarScreen);
            else if (row.kind === "barscreentoggle") Preferences.setBarShown(shownBarScreen, !Preferences.barShown(shownBarScreen));
            else if (row.kind === "language") Preferences.setLanguage(row.code);
            else if (row.kind === "weatherplace") {
                Preferences.setWeatherPlace(row.place);
                Weather.clearMatches();
            } else if (row.kind === "weatherclear") Preferences.setWeatherPlace(null);
            else if (row.kind === "placement") Placement.edit(row.panel);
            else if (row.kind === "deletetheme") Preferences.deleteTheme(Preferences.theme);
            else if (row.kind === "exportthemes") ThemeFile.exportThemes();
            else if (row.kind === "deletepalette") PaletteEditor.remove();
            else if (row.kind === "importthemes") ThemeFile.importThemes();
            else if (row.kind === "updatecheck") Preferences.setUpdateCheck(!Preferences.updateCheck);
            else if (row.kind === "apptheme") Preferences.setAppTheme(row.app, !Preferences.appThemeOn(row.app));
            else if (row.kind === "update" && Updates.isClone) {
                if (Updates.behind > 0) {
                    Updates.update();
                    return false;
                }
                Updates.check();
            }
            break;
        }
        return true;
    }

    function adjustRow(row, step: int) {
        if (!row) return;
        if (row.type === "radius") Preferences.setRadius(Preferences.radius + step * 2);
        else if (row.type === "fontsize") Preferences.setFontSize(Preferences.fontSize + step);
        else if (row.type === "opacity") Preferences.setOpacity(Preferences.opacity - step * 0.05);
        else if (row.type === "time") AutoTheme.changeTime(row.which, step);
    }

    function setChoice(kind: string, value: string) {
        if (kind === "weatherunit") return Preferences.setWeatherUnit(value);
        if (kind === "mode") return AutoTheme.setMode(value);
        if (kind === "automode") return AutoTheme.setKind(value);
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
        if (kind === "terminal") return Preferences.setTerminal(value);
        if (kind === "theme") return value === "custom" || Preferences.setTheme(value);
        if (kind === "blur") return Preferences.setBlur(value === "on");
        if (kind.startsWith("look:")) return Preferences.setLookValue(kind.slice(5), value);
        if (kind.startsWith("lookpair:")) {
            const [, key, detail] = kind.split(":");
            const [main, sub] = value.split(":");
            if (!Preferences.lookOptions[key].includes(main)) return false;
            // one write for both keys (two in a row could lose the first)
            Preferences.setLook(sub && Preferences.lookOptions[detail].includes(sub) ? { [key]: main, [detail]: sub } : { [key]: main });
            return true;
        }
        if (kind === "dockenabled") {
            Preferences.setDock("enabled", value === "on");
            return;
        }
        if (kind.startsWith("dock")) {
            Preferences.setDock(kind.slice(4), value);
            return;
        }
        if (kind === "barstyle") {
            Preferences.setBarStyle(shownBarScreen, value);
            return;
        }
        if (kind === "barposition") {
            Preferences.setBarPosition(shownBarScreen, value);
            return;
        }
        if (kind === "barwidgetscreen") {
            barScreen = value;
            return;
        }
        if (kind.startsWith("position:") && value === "custom") Placement.edit(kind.slice(9));
        else if (kind.startsWith("position:")) Preferences.setPosition(kind.slice(9), value);
        else ColorScheme.settings[kind] = value;
    }

    onPageKindChanged: {
        heldWidget = "";
        if (pageKind === "about" && !Updates.checking) Updates.check();
        if (pageKind === "apps") AppThemes.checkSetup();
    }
    Connections {
        target: Launcher
        function onInPageChanged() {
            if (!Launcher.inPage) root.heldWidget = "";
        }
    }

    Connections {
        target: Launcher
        function onOpenChanged() {
            if (Launcher.open) {
                Wallpapers.refresh();
                Preferences.forgetFonts();
                SystemTime.refresh();
                SystemTime.loadZones();
            } else {
                root.tzRegion = "";
                root.barScreen = "";
                root.paletteOpen = false;
                root.openSections = { colors: true };
                root.openFolders = {};
                root.dirChoices = "";
                Weather.clearMatches();
            }
        }
    }
}
