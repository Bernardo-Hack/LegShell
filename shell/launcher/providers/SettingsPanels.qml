import Quickshell
import QtQuick
import qs.config
import qs.services

Scope {
    id: root

    required property var provider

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
    property string draggedWidget: ""
    property var dropTarget: null

    function moveHeld(dx: int, dy: int) {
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
        provider.focusRow = provider.pageRows.findIndex(r => r.key === "barorder:" + names[si]);
        provider.focusOption = index;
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
        return provider.sectioned(sections);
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

    function useRow(row, alt: bool): bool {
        if (row.type === "barorder") {
            const widget = row.options[provider.focusOption]?.value;
            if (heldWidget) heldWidget = "";
            else if (widget && alt) heldWidget = widget;
            else if (widget) Preferences.setBarWidget(shownBarScreen, widget, !Preferences.barWidget(shownBarScreen, widget));
            return true;
        }
        if (row.type !== "action") return false;
        if (row.kind === "barlayoutreset") Preferences.resetBarLayout(shownBarScreen);
        else if (row.kind === "barlayoutcopy") Preferences.copyBarLayout(shownBarScreen);
        else if (row.kind === "barscreentoggle") Preferences.setBarShown(shownBarScreen, !Preferences.barShown(shownBarScreen));
        else if (row.kind === "placement") Placement.edit(row.panel);
        else return false;
        return true;
    }

    function setChoice(kind: string, value: string): bool {
        if (kind === "dockenabled") Preferences.setDock("enabled", value === "on");
        else if (kind.startsWith("dock")) Preferences.setDock(kind.slice(4), value);
        else if (kind === "barstyle") Preferences.setBarStyle(shownBarScreen, value);
        else if (kind === "barposition") Preferences.setBarPosition(shownBarScreen, value);
        else if (kind === "barwidgetscreen") barScreen = value;
        else if (kind.startsWith("position:") && value === "custom") Placement.edit(kind.slice(9));
        else if (kind.startsWith("position:")) Preferences.setPosition(kind.slice(9), value);
        else return false;
        return true;
    }

    Connections {
        target: root.provider
        function onPageKindChanged() { root.heldWidget = ""; }
    }
    Connections {
        target: Launcher
        function onInPageChanged() {
            if (!Launcher.inPage) root.heldWidget = "";
        }
        function onOpenChanged() {
            if (!Launcher.open) root.barScreen = "";
        }
    }
}
