import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.launcher
import qs.services
import qs.theme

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
                    I18n.t("Tema") + " " + lookPage.themeLabel(Preferences.theme).toLowerCase()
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
                subtitle: [I18n.t("Barra") + " " + panelsPage.barScreensText(), Preferences.dockEnabled
                    ? I18n.t("dock %1", panelsPage.dockLabel("position", Preferences.dockPosition).toLowerCase())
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
                           timePage.zoneLabel(SystemTime.timezone)].filter(s => s).join(" · "),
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
        case "appearance": return lookPage.themeRows();
        case "panels": return panelsPage.panelsRows();
        case "wallpaper": return wallpaperRows();
        case "weather": return weatherRows();
        case "language": return timePage.languageRows();
        case "apps": return appsRows();
        case "about": return aboutRows();
        }
        return [];
    }

    SettingsPanels { id: panelsPage; provider: root }
    SettingsLook { id: lookPage; provider: root }
    SettingsTime { id: timePage; provider: root }
    readonly property var pages: [panelsPage, lookPage, timePage]

    holding: panelsPage.heldWidget !== ""
    property alias heldWidget: panelsPage.heldWidget
    property alias draggedWidget: panelsPage.draggedWidget
    property alias dropTarget: panelsPage.dropTarget
    readonly property string shownBarScreen: panelsPage.shownBarScreen
    function moveHeld(row, dx: int, dy: int) { panelsPage.moveHeld(dx, dy); }
    function togglePalette(row) { lookPage.togglePalette(row); }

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
        if (u.isClone && u.userModels.length > 0) list.push(...sectioned([userSyncSection()]));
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

    readonly property var userFileInfo: ({
        "animations.lua": I18n.t("Animações das janelas"),
        "autostart.lua": I18n.t("Programas abertos com o Hyprland"),
        "binds.lua": I18n.t("Atalhos de janelas, workspaces e apps"),
        "decorations.lua": I18n.t("Bordas, cantos, sombra e blur"),
        "inputs.lua": I18n.t("Teclado, mouse, touchpad e gestos"),
        "layouts.lua": I18n.t("Ajustes dos layouts"),
        "misc.lua": I18n.t("Opções gerais"),
        "monitors.lua": I18n.t("Monitores, refeitos com os de agora"),
        "rules.lua": I18n.t("Regras de janelas e apps"),
        "variables.lua": I18n.t("Variáveis: monitores, apps, cores"),
        "workspaces.lua": I18n.t("Workspaces e o layout de cada um")
    })

    function userSyncSection(): var {
        const u = Updates;
        const integrate = u.installMode === "integrate";
        return {
            name: "about:usersync", icon: "folder-sync", title: I18n.t("Arquivos do Hyprland"),
            subtitle: integrate ? I18n.t("não usados com --integrate")
                : u.userSync.length === 0 ? I18n.t("todos seus")
                : u.userSync.length === 1 ? I18n.t("1 sincronizado com o repositório")
                : I18n.t("%1 sincronizados com o repositório", u.userSync.length),
            rows: () => [
                { key: "about:usersync:note", type: "note",
                  title: integrate
                    ? I18n.t("A instalação com --integrate usa o seu hyprland.lua, sem os arquivos de user/.")
                    : I18n.t("Os ligados são trocados pelo modelo do repositório a cada atualização; o seu fica em ~/.local/state/legshell/user-sync-<data>/. Os desligados são seus e nunca mudam.") },
                ...u.userModels.map((n, i) => ({
                    key: "usersync:" + n, type: "action", kind: "usersync", file: n,
                    half: i % 2 === 0 ? "left" : "right", muted: true,
                    icon: "file-sliders", title: "user/" + n,
                    subtitle: root.userFileInfo[n] ?? "", hint: "", toggle: u.userSyncOn(n)
                }))
            ]
        };
    }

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


    function submitRow(row, text: string): string {
        for (const page of pages) {
            const answer = page.submitRow?.(row, text) ?? null;
            if (answer !== null) return answer;
        }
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
        return "";
    }

    function useRow(row, alt: bool): bool {
        if (!row) return true;
        if (pages.some(page => page.useRow(row, alt))) return true;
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
        case "wallpaper":
            ColorScheme.settings.wallpaper = row.path;
            break;
        case "action":
            if (row.kind === "weatherplace") {
                Preferences.setWeatherPlace(row.place);
                Weather.clearMatches();
            } else if (row.kind === "weatherclear") Preferences.setWeatherPlace(null);
            else if (row.kind === "updatecheck") Preferences.setUpdateCheck(!Preferences.updateCheck);
            else if (row.kind === "usersync") Updates.setUserSync(row.file, !row.toggle);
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
        if (row) lookPage.adjustRow(row, step);
    }

    function setChoice(kind: string, value: string) {
        if (pages.some(page => page.setChoice(kind, value))) return;
        if (kind === "weatherunit") Preferences.setWeatherUnit(value);
        else if (kind === "terminal") Preferences.setTerminal(value);
    }

    onPageKindChanged: {
        if (pageKind === "about" && !Updates.checking) Updates.check();
        if (pageKind === "apps") AppThemes.checkSetup();
    }

    Connections {
        target: Launcher
        function onOpenChanged() {
            if (Launcher.open) {
                Wallpapers.refresh();
            } else {
                root.openFolders = {};
                root.dirChoices = "";
                Weather.clearMatches();
            }
        }
    }
}
