pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// The shell's own preferences (changed in the launcher's Configurações section).
// Theme colors and wallpaper live in theme/ColorScheme.qml; this file holds the rest.
//
// This module (qs.config) imports nothing from the shell, so both qs.theme and
// qs.services can use it without import cycles.
//
// Saved in ~/.local/state/quickshell/by-shell/<id>/preferences.json (watched:
// editing it by hand also works).
Singleton {
    id: root

    // ===== Login screen mode (greeter.qml) =====
    // The greeter runs as the "greeter" user, who can't read your home: it gets
    // your look from greeterDir/appearance.json instead, which your session
    // keeps up to date (services/GreeterSync.qml). Read-only there.
    readonly property bool greeter: Quickshell.env("QS_GREETER") === "1"
    readonly property string greeterDir: Quickshell.env("QS_GREETER_DIR") || "/var/lib/qs-greeter"

    FileView {
        id: appearanceFile
        path: root.greeter ? root.greeterDir + "/appearance.json" : ""
        blockLoading: true
        printErrors: false
    }
    // { user, language, radius, opacity, look: {...}, font, fontSize, mode, colors: {...},
    //   wallpaper: "file name" }
    readonly property var appearance: greeter ? parsed(appearanceFile.text(), {}) : null

    // A value saved as JSON text; fallback when it's empty, null or broken
    function parsed(text: string, fallback: var): var {
        try { return JSON.parse(text || "null") ?? fallback; } catch (e) { return fallback; }
    }

    // Interface language: "pt" (Português do Brasil) or "en" (English). See I18n.qml.
    // Not chosen yet: the system's ($LANG: Portuguese → pt, anything else → en)
    readonly property string systemLanguage: (Quickshell.env("LANG") ?? "").startsWith("pt") ? "pt" : "en"
    readonly property string language: appearance?.language ?? (adapter.language || systemLanguage)

    // ===== Look (Configurações → Aparência → Tema) =====
    // Corner radius, transparency, blur, border, texture and density, saved
    // together as ONE JSON string (adapter.look, with the keys in lookKeys; one
    // property per change, see positionProps). Files from before it kept radius
    // and opacity as their own properties: those are still read until the
    // first change. The login screen gets it in appearance.json.
    readonly property var look: {
        if (greeter) return appearance?.look ?? {};
        return parsed(adapter.look, {});
    }
    // Values of the default theme, used for anything the saved look lacks
    readonly property var lookDefaults: ({
        radius: 12, opacity: 1, blur: true, border: "thin", borderColor: "outline",
        texture: "none", textureStrength: "medium", density: "normal", shadow: "none",
        buttons: "tinted"
    })
    readonly property var lookKeys: Object.keys(lookDefaults)
    // The values the text keys can take (Theme.qml turns them into sizes and colors)
    readonly property var lookOptions: ({
        border: ["none", "thin", "bold"],               // 0 / 1 / 2 px
        borderColor: ["outline", "primary"],            // discreet / the accent color
        texture: ["none", "grain", "paper", "dots"],    // assets/textures/<name>.png
        textureStrength: ["light", "medium", "strong"],
        density: ["compact", "normal", "spacious"],     // scales Theme.spacing
        shadow: ["none", "soft", "strong"],
        buttons: ["tinted", "filled"]                   // PillButton: see there
    })
    function lookChoice(key: string): string {
        return lookOptions[key].includes(look[key]) ? look[key] : lookDefaults[key];
    }

    // Corner radius in px for the "large" corners (panels, launcher, bar).
    // The smaller ones and the pills follow it (see Theme.radius).
    readonly property int radius: appearance?.radius ?? look.radius ?? adapter.radius
    readonly property int maxRadius: 24

    // Folders the Configurações → Wallpaper page lists images from (each
    // searched a few levels deep), in the order they were added. The wallpaper
    // itself is in theme/ColorScheme.qml. Before there was a list there was one
    // folder (adapter.wallpaperDir): it's the list until the list is changed.
    readonly property var wallpaperDirs: {
        const list = parsed(adapter.wallpaperDirs, null);
        if (Array.isArray(list)) return list;
        return adapter.wallpaperDir ? [adapter.wallpaperDir] : [];
    }
    readonly property string wallpaperDir: wallpaperDirs[0] ?? ""

    // Opacity of the bar and panel backgrounds: 1 = solid, minOpacity = most
    // see-through. Applied through Theme.colors.panel. (Text and icons stay solid.)
    readonly property real opacity: appearance?.opacity ?? look.opacity ?? adapter.opacity
    readonly property real minOpacity: 0.3

    // Blur behind the see-through panels. Drawn by Hyprland, switched by
    // services/WindowLook.qml. (Only visible with some transparency.)
    readonly property bool blur: look.blur ?? true

    // Outline of the panels, popups and cards (components/Surface.qml)
    readonly property string border: lookChoice("border")
    readonly property string borderColor: lookChoice("borderColor")
    // A faint pattern over the panels' color, and how strong it shows
    readonly property string texture: lookChoice("texture")
    readonly property string textureStrength: lookChoice("textureStrength")
    // Room inside and between things (Theme.spacing)
    readonly property string density: lookChoice("density")
    // A shadow under the panels, popups and cards (Theme.surface.shadow*)
    readonly property string shadow: lookChoice("shadow")
    // Buttons tinted with their color, or solid in it (components/PillButton.qml)
    readonly property string buttons: lookChoice("buttons")

    // Themes: ready-made sets of the look's values (what they don't say is as
    // in lookDefaults). Picking one copies them all. The theme in use isn't
    // saved, it's found by comparing: change one value and it's "custom"; put
    // it back and the theme is found again. The names shown are in the
    // settings page (SettingsProvider.themeLabel).
    readonly property var themes: [
        { name: "default" },                                         // the original look
        { name: "glass", radius: 16, opacity: 0.55 },                // see-through, blurred
        { name: "soft", radius: 24, opacity: 0.8, border: "none", density: "spacious", shadow: "soft" },
        { name: "solid", radius: 6, blur: false, border: "none", shadow: "soft", buttons: "filled" },
        { name: "square", radius: 0, opacity: 0.9, blur: false, border: "bold", density: "compact", buttons: "filled" },
        { name: "grain", opacity: 0.85, texture: "grain" },
        { name: "paper", radius: 8, blur: false, texture: "paper", shadow: "soft" }
    ].map(t => Object.assign({}, lookDefaults, t))

    // Your own themes (Configurações → Aparência → Salvar como tema): a look
    // saved under a name. adapter.userThemes: JSON [{ label, radius, ... }].
    // Here as { name: "user:<label>", label, ...the look }, after the ready ones.
    readonly property var userThemes: {
        const saved = parsed(adapter.userThemes, []);
        return (Array.isArray(saved) ? saved : [])
            .filter(t => typeof t?.label === "string" && t.label !== "")
            .map(t => Object.assign(cleanLook(t), { name: "user:" + t.label, label: t.label }));
    }
    readonly property var allThemes: themes.concat(userThemes)
    readonly property int maxThemeName: 32

    // A valid look from any object: missing or wrong values become the defaults
    function cleanLook(t: var): var {
        const out = {};
        for (const k of lookKeys) {
            const v = t?.[k];
            if (lookOptions[k]) out[k] = lookOptions[k].includes(v) ? v : lookDefaults[k];
            else if (k === "blur") out[k] = typeof v === "boolean" ? v : lookDefaults[k];
            else if (k === "radius") out[k] = typeof v === "number" ? Math.round(Math.max(0, Math.min(maxRadius, v))) : lookDefaults[k];
            else if (k === "opacity") out[k] = typeof v === "number" ? Math.round(Math.max(minOpacity, Math.min(1, v)) * 100) / 100 : lookDefaults[k];
        }
        return out;
    }

    // (the texture's strength doesn't count while there's no texture)
    function sameLook(t: var): bool {
        return lookKeys.every(k => t[k] === root[k]
            || (k === "textureStrength" && t.texture === "none" && root.texture === "none"));
    }
    readonly property string theme: allThemes.find(t => sameLook(t))?.name ?? "custom"

    // Font of the text in the bar and panels (Theme.font.family). The icons are
    // a font of their own (Lucide) and don't change.
    readonly property string defaultFont: "Noto Sans Mono"
    readonly property string fontFamily: {
        const wanted = appearance?.font || adapter.fontFamily;
        // Not installed (anymore)? Back to the default
        return wanted && Qt.fontFamilies().includes(wanted) ? wanted : defaultFont;
    }

    // Fonts worth offering: the installed families, without the 200+ Noto
    // variants for other scripts (Noto Sans Arabic, Thai...) and the icon/symbol fonts.
    // Worked out once and kept (the Aparência page asks on every key / hover).
    // A binding, not a cache filled on the first call: writing a property while
    // the launcher computes its rows made a binding loop. forgetFonts() bumps
    // fontsRead so the list is read again (fonts installed meanwhile).
    property int fontsRead: 0
    readonly property var installedFonts: {
        fontsRead;
        const icons = /awesome|icomoon|octicons|powerline|emoji|symbol|lucide|tabler|material|codicon|weather|pomodoro|math|\bicons?\b/i;
        return [...new Set(Qt.fontFamilies())]
            .filter(f => !f.startsWith("Noto ") || /^Noto (Sans|Serif)( Mono| Display)?$/.test(f))
            .filter(f => !icons.test(f))
            .filter(f => !["Monospace", "Sans Serif", "Serif", "Sans"].includes(f))   // fontconfig aliases
            .sort((a, b) => a.localeCompare(b));
    }
    function fonts(): var { return installedFonts; }
    function forgetFonts() { fontsRead++; }

    // Text size: the "normal" size in px (Theme.font.size.normal); small and
    // large follow it (±2). The bar, the launcher's rows and tabs grow with it.
    readonly property int fontSize: appearance?.fontSize ?? adapter.fontSize
    readonly property int minFontSize: 10
    readonly property int maxFontSize: 16

    function setFontSize(px: real) {
        adapter.fontSize = Math.round(Math.max(minFontSize, Math.min(maxFontSize, px)));
    }

    // "" or the default = back to the default
    function setFont(name: string): bool {
        if (!name || name === defaultFont) { adapter.fontFamily = ""; return true; }
        if (!Qt.fontFamilies().includes(name)) return false;
        adapter.fontFamily = name;
        return true;
    }

    // Inactivity (services/Idle.qml turns these into hypridle's config):
    // minutes without input until the session locks / the screens turn off /
    // the PC suspends. 0 = never.
    readonly property int idleLock: adapter.idleLock
    readonly property int idleScreenOff: adapter.idleScreenOff
    readonly property int idleSuspend: adapter.idleSuspend

    function setIdle(name: string, minutes: int): bool {
        const prop = ({ lock: "idleLock", screenOff: "idleScreenOff", suspend: "idleSuspend" })[name];
        if (!prop || minutes < 0 || minutes > 24 * 60) return false;
        adapter[prop] = Math.round(minutes);
        return true;
    }

    // Where the panels sit on screen (Configurações → Painéis):
    //   bar            "top" | "bottom" (the default: each monitor can have its
    //                  own, barPositionOf)
    //   notifications  "top-left" | "top-center" | "top-right" | "bottom-left" | "bottom-center" | "bottom-right" | "custom"
    //   osd            "top" | "center" | "bottom" | "custom"
    //   launcher       "center" | "top" | "custom"
    // "custom" = the panel's top-left corner at customPosition(panel), in px from
    // the monitor's top-left (set by dragging it: panels/PlacementEditor.qml).
    readonly property var positionOptions: ({
        bar: ["top", "bottom"],
        notifications: ["top-left", "top-center", "top-right", "bottom-left", "bottom-center", "bottom-right", "custom"],
        osd: ["top", "center", "bottom", "custom"],
        launcher: ["center", "top", "custom"]
    })
    // Panels that can be placed by hand
    readonly property var placeable: ["notifications", "osd", "launcher"]

    // Stored as ONE string per panel: "<position>" or "<position>@x,y", the
    // custom place riding along so it's remembered after picking a preset
    // ("top@300,120"). One property per change on purpose: changing two adapter
    // properties in a row could lose the second one (seen with x/y).
    readonly property var positionProps: ({
        bar: "barPosition",
        notifications: "notificationPosition",
        osd: "osdPosition",
        launcher: "launcherPosition"
    })

    function splitPlace(raw: string): var {
        const [pos, xy] = (raw ?? "").split("@");
        const c = xy ? xy.split(",").map(Number) : [];
        return { pos, custom: c.length === 2 && c[0] >= 0 && c[1] >= 0 ? { x: c[0], y: c[1] } : null };
    }

    readonly property string barPosition: splitPlace(adapter.barPosition).pos
    readonly property string notificationPosition: splitPlace(adapter.notificationPosition).pos
    readonly property string osdPosition: splitPlace(adapter.osdPosition).pos
    readonly property string launcherPosition: splitPlace(adapter.launcherPosition).pos

    function position(panel: string): string {
        const prop = positionProps[panel];
        return prop ? splitPlace(adapter[prop]).pos : "";
    }

    // { x, y } of a panel's custom place, or null if it was never set
    function customPosition(panel: string): var {
        const prop = positionProps[panel];
        return prop ? splitPlace(adapter[prop]).custom : null;
    }

    function setPosition(panel: string, value: string): bool {
        const prop = positionProps[panel];
        if (!prop || !positionOptions[panel].includes(value)) return false;
        const c = customPosition(panel);
        if (value === "custom" && !c) return false;   // never placed yet
        adapter[prop] = c ? `${value}@${c.x},${c.y}` : value;
        return true;
    }

    // "bottom-left", or "custom (812, 40)"
    function positionText(panel: string): string {
        const c = customPosition(panel);
        return position(panel) === "custom" && c ? `custom (${c.x}, ${c.y})` : position(panel);
    }

    // Saves the custom place AND switches the panel to it
    function setCustomPosition(panel: string, x: int, y: int): bool {
        if (!placeable.includes(panel) || x < 0 || y < 0 || x > 16384 || y > 16384) return false;
        adapter[positionProps[panel]] = `custom@${Math.round(x)},${Math.round(y)}`;
        return true;
    }

    // ===== The bar, on each monitor =====
    // Each monitor's bar is its own (Configurações → Painéis), by the monitor's
    // connector name (screen.name: "DP-3", "HDMI-A-1"):
    //   shown or not          barShown(screen)
    //   its style             barStyleOf(screen): "classic" (widgets only) or
    //                         "merged" (the widgets at the ends, the dock's apps
    //                         in the middle; the dock itself then stays off there)
    // and, for the style in use (each style keeps its own):
    //   where                 barPositionOf(screen) (not set: barPosition):
    //                         top / bottom, and left / right for a merged one
    //   its widgets' order    barLayoutOf(screen): { left: [...], center: [...], right: [...] }
    //   which ones are on     barWidget(screen, widget)
    // Only what differs from the default is stored, so a new monitor starts
    // with the whole bar. ONE property (JSON) for it all: the classic bar's
    // settings at the monitor's level, the merged one's under "merged":
    //   { "DP-3": { hidden: true, style: "merged", position: "bottom", off: ["tray"], layout: {...},
    //               merged: { position: "left", off: [], layout: {...} } } }
    // A monitor with no "merged" yet: its merged bar starts as a copy of its
    // classic one (and keeps it from its first change on); while the classic
    // order is the default one, with the merged bar's own default order.
    readonly property var barSectionNames: ["left", "center", "right"]
    readonly property var barStyles: ["classic", "merged"]
    // Where each style can go
    readonly property var barPlaces: ({ classic: ["top", "bottom"], merged: ["top", "bottom", "left", "right"] })
    // Each style's default order (a merged bar has only its two ends: its
    // middle section stays empty)
    readonly property var defaultBarLayouts: ({
        classic: {
            left: ["launcher", "stats", "workspaces", "window"],
            center: ["date", "keepawake", "privacy", "clock"],
            right: ["media", "tray", "notifications", "network", "volume", "power"]
        },
        merged: {
            left: ["launcher", "workspaces", "date", "clock", "media", "privacy", "keepawake", "window", "stats"],
            center: [],
            right: ["tray", "notifications", "network", "volume", "power"]
        }
    })
    readonly property var barWidgets: [].concat(...barSectionNames.map(s => defaultBarLayouts.classic[s]))   // (no flatMap in QML)

    readonly property var barScreens: parsed(adapter.barScreens, {})

    // One style's settings in a monitor's entry, as saved: { position, off, layout }
    // (a merged bar not set yet: a copy of the classic one's)
    function barStyleEntry(entry, style: string): var {
        const e = entry ?? {};
        const classic = { position: e.position, off: e.off, layout: e.layout };
        return style === "merged" ? (e.merged ?? classic) : classic;
    }
    function barSettings(screen: string): var { return barStyleEntry(barScreens[screen], barStyleOf(screen)); }

    function barShown(screen: string): bool { return !barScreens[screen]?.hidden; }
    function barWidget(screen: string, widget: string): bool {
        return !(barSettings(screen).off ?? []).includes(widget);
    }
    function barStyleOf(screen: string): string {
        return barScreens[screen]?.style === "merged" ? "merged" : "classic";
    }
    function barPositionsOf(screen: string): var { return barPlaces[barStyleOf(screen)]; }
    function barPositionOf(screen: string): string {
        const pos = barSettings(screen).position;
        return barPositionsOf(screen).includes(pos) ? pos : barPosition;
    }
    // A bar with the apps, shown on this monitor (the dock stays off there)
    function barHasApps(screen: string): bool { return barShown(screen) && barStyleOf(screen) === "merged"; }
    // Its sections: a merged bar has only two, its ends (what's in the middle
    // section goes to the end of the first one)
    function barSectionsOf(screen: string): var {
        return barStyleOf(screen) === "merged" ? ["left", "right"] : barSectionNames;
    }

    // A saved order, cleaned: unknown names out, each widget once, and a widget
    // missing from it (a new one) back in its style's default section, at the
    // end. Nothing saved: the style's default order. For a merged bar, the
    // middle section joins the end of the first one.
    function cleanBarLayout(saved, style: string): var {
        const defaults = defaultBarLayouts[style] ?? defaultBarLayouts.classic;
        const seen = new Set();
        const out = {};
        for (const sec of barSectionNames) {
            const list = Array.isArray(saved?.[sec]) ? saved[sec] : defaults[sec];
            out[sec] = list.filter(w => barWidgets.includes(w) && !seen.has(w) && seen.add(w));
        }
        for (const sec of barSectionNames)
            for (const w of defaults[sec]) if (!seen.has(w)) out[sec].push(w);
        if (style === "merged") {
            out.left = out.left.concat(out.center);
            out.center = [];
        }
        return out;
    }
    function barLayoutOf(screen: string): var { return cleanBarLayout(barSettings(screen).layout, barStyleOf(screen)); }
    function isDefaultBarLayout(saved, style: string): bool {
        return !saved || JSON.stringify(cleanBarLayout(saved, style)) === JSON.stringify(cleanBarLayout(null, style));
    }
    function barLayoutIsDefault(screen: string): bool {
        return isDefaultBarLayout(barSettings(screen).layout, barStyleOf(screen));
    }

    function setBarShown(screen: string, shown: bool) {
        editBarScreen(screen, s => s.hidden = !shown);
    }
    function setBarStyle(screen: string, style: string): bool {
        if (!barStyles.includes(style)) return false;
        editBarScreen(screen, s => s.style = style);
        return true;
    }
    function setBarPosition(screen: string, position: string): bool {
        if (!barPositionsOf(screen).includes(position)) return false;
        editBarSettings(screen, s => s.position = position);
        return true;
    }
    function setBarWidget(screen: string, widget: string, on: bool): bool {
        if (!barWidgets.includes(widget)) return false;
        editBarSettings(screen, s => {
            const off = (s.off ?? []).filter(w => w !== widget);
            s.off = on ? off : off.concat([widget]);
        });
        return true;
    }
    // Puts a widget in a section at a position (counted without the widget
    // itself: the list as it is once it's taken out)
    function moveBarWidget(screen: string, widget: string, section: string, index: int): bool {
        if (!barWidgets.includes(widget) || !barSectionsOf(screen).includes(section)) return false;
        const layout = barLayoutOf(screen);
        const out = {};
        for (const sec of barSectionNames) out[sec] = layout[sec].filter(w => w !== widget);
        out[section].splice(Math.max(0, Math.min(index, out[section].length)), 0, widget);
        editBarSettings(screen, s => s.layout = out);
        return true;
    }
    function resetBarLayout(screen: string) {
        editBarSettings(screen, s => delete s.layout);
    }
    // This monitor's order and widgets (on / off) on the others too, for the
    // same style (a merged bar's go to the others' merged bars)
    function copyBarLayout(screen: string) {
        const style = barStyleOf(screen);
        const from = barSettings(screen);
        const all = Object.assign({}, barScreens);
        for (const s of Quickshell.screens) {
            if (s.name === screen) continue;
            const entry = Object.assign({}, all[s.name] ?? {});
            const target = style === "merged" ? Object.assign({}, barStyleEntry(entry, "merged")) : entry;
            target.layout = from.layout;
            target.off = from.off;
            if (style === "merged") entry.merged = target;
            all[s.name] = entry;
        }
        saveBarScreens(all);
    }

    // Changes one monitor's entry (a copy), then saves
    function editBarScreen(screen: string, change) {
        if (!screen) return;
        const all = Object.assign({}, barScreens);
        all[screen] = Object.assign({}, all[screen] ?? {});
        change(all[screen]);
        saveBarScreens(all);
    }
    // Changes the settings of the style in use (a merged bar's: its own from
    // now on, starting from what it shows)
    function editBarSettings(screen: string, change) {
        const merged = barStyleOf(screen) === "merged";
        editBarScreen(screen, s => {
            if (!merged) return change(s);
            s.merged = Object.assign({}, barStyleEntry(s, "merged"));
            change(s.merged);
        });
    }
    // What's the default isn't kept; a monitor back to all-default is dropped
    // (a merged bar's own settings stay, even all-default: they're no longer
    // the classic one's)
    function saveBarScreens(all) {
        for (const name of Object.keys(all)) {
            const e = all[name];
            // (older files: a side position at the monitor's level was the merged bar's)
            if (!e.merged && barPlaces.merged.includes(e.position) && !barPlaces.classic.includes(e.position))
                e.merged = barStyleEntry(e, "merged");
            if (!e.hidden) delete e.hidden;
            if (e.style !== "merged") delete e.style;
            for (const [entry, style] of [[e, "classic"], [e.merged, "merged"]]) {
                if (!entry) continue;
                if (!entry.off?.length) delete entry.off;
                if (!barPlaces[style].includes(entry.position) || entry.position === barPosition) delete entry.position;
                if (isDefaultBarLayout(entry.layout, style)) delete entry.layout;
            }
            if (Object.keys(e).length === 0) delete all[name];
        }
        adapter.barScreens = Object.keys(all).length ? JSON.stringify(all) : "";
    }

    // ===== The dock (panels/DockPanel.qml, services/Dock.qml) =====
    // ONE property (JSON) for it all; only what differs from the default is kept:
    //   { enabled: false, position: "left", hide: "always", size: "large",
    //     pinned: ["firefox", "org.kde.dolphin"] }
    //   position  "bottom" | "left" | "right" (the same on every monitor)
    //   hide      "windows" = hides when a window touches it, "always" = only
    //             with the mouse at the screen's edge, "never" = always there
    //   size      the icons: "small" | "medium" | "large"
    //   pinned    desktop entry ids (DesktopEntry.id), in the dock's order
    readonly property var dockOptions: ({
        position: ["bottom", "left", "right"],
        hide: ["windows", "always", "never"],
        size: ["small", "medium", "large"]
    })
    readonly property var dockDefaults: ({ enabled: true, position: "bottom", hide: "windows", size: "medium" })
    readonly property var dockSaved: parsed(adapter.dock, {})
    readonly property bool dockEnabled: dockSaved.enabled !== false
    readonly property string dockPosition: dockOptions.position.includes(dockSaved.position) ? dockSaved.position : dockDefaults.position
    readonly property string dockHide: dockOptions.hide.includes(dockSaved.hide) ? dockSaved.hide : dockDefaults.hide
    readonly property string dockSize: dockOptions.size.includes(dockSaved.size) ? dockSaved.size : dockDefaults.size
    readonly property var dockPinned: Array.isArray(dockSaved.pinned)
        ? dockSaved.pinned.filter((id, i, all) => typeof id === "string" && id && all.indexOf(id) === i) : []

    // key: "enabled" (bool) | "position" | "hide" | "size"
    function setDock(key: string, value): bool {
        if (key === "enabled") return saveDock({ enabled: !!value });
        if (!dockOptions[key]?.includes(value)) return false;
        return saveDock({ [key]: value });
    }
    function setDockPinned(ids: var): bool {
        return saveDock({ pinned: ids.filter((id, i) => typeof id === "string" && id && ids.indexOf(id) === i) });
    }
    function saveDock(change: var): bool {
        const all = Object.assign({}, dockSaved, change);
        for (const k of Object.keys(dockDefaults)) if (all[k] === dockDefaults[k]) delete all[k];
        if (!all.pinned?.length) delete all.pinned;
        adapter.dock = Object.keys(all).length ? JSON.stringify(all) : "";
        return true;
    }

    // Launcher size, FIXED (it doesn't follow its content: growing and shrinking
    // under the mouse got in the way). Stored as "1100x620"; 0 / "" = the default,
    // which AppLauncher works out from the text size. Kept inside the screen.
    // Plus how much of its width the list takes, in % (the preview gets the
    // rest): "1100x620x45"; left out = defaultLauncherList.
    // (ONE adapter property for all three: two written in a row could lose one)
    readonly property var launcherSize: (adapter.launcherSize || "0x0").split("x").map(Number)
    readonly property int launcherWidth: launcherSize[0] || 0
    readonly property int launcherHeight: launcherSize[1] || 0
    readonly property int launcherList: launcherSize[2] || defaultLauncherList
    readonly property int minLauncherWidth: 720
    readonly property int minLauncherHeight: 360
    readonly property int defaultLauncherList: 40
    readonly property int minLauncherList: 25
    readonly property int maxLauncherList: 75

    // list: 0 = keep the current one
    function setLauncherSize(width: int, height: int, list: int): bool {
        if ((width !== 0 && width < minLauncherWidth) || (height !== 0 && height < minLauncherHeight)
            || width > 16384 || height > 16384) return false;
        if (list === 0) list = launcherList;
        if (list < minLauncherList || list > maxLauncherList) return false;
        const size = `${Math.round(width)}x${Math.round(height)}`;
        adapter.launcherSize = list !== defaultLauncherList ? `${size}x${Math.round(list)}`
            : width || height ? size : "";
        return true;
    }

    // Terminal for terminal apps and commands (services/Run.qml): "" = automatic
    // ($TERMINAL, else the first one installed)
    readonly property string terminal: adapter.terminal
    function setTerminal(name: string) { adapter.terminal = name; }

    // Apps whose colors follow the shell's theme (services/AppThemes.qml),
    // each one on unless turned off in Configurações → Aplicativos → Tema dos
    // apps. Saved as the list of the ones turned off, so a new app starts on.
    //   system   dark/light through gsettings (GTK apps, browsers, portals)
    //   gtk qt kde kitty alacritty btop vscode zsh   each one's color file
    readonly property var appThemeNames: ["system", "gtk", "qt", "kde", "kitty", "alacritty", "btop", "vscode", "zsh"]
    readonly property var appThemesOff: {
        const list = parsed(adapter.appThemesOff, []);
        return Array.isArray(list) ? list.filter(n => appThemeNames.includes(n)) : [];
    }
    function appThemeOn(name: string): bool { return !appThemesOff.includes(name); }
    function setAppTheme(name: string, on: bool): bool {
        if (!appThemeNames.includes(name)) return false;
        const rest = appThemesOff.filter(n => n !== name);
        adapter.appThemesOff = JSON.stringify(on ? rest : rest.concat([name]));
        return true;
    }

    // Look for LegShell updates on its own (services/Updates.qml: a few
    // minutes after the start, then every 6 h) and notify when there's one
    readonly property bool updateCheck: adapter.updateCheck
    function setUpdateCheck(on: bool) { adapter.updateCheck = on; }
    // The remote commit the last update notification was about (not again for it)
    readonly property string updateNotified: adapter.updateNotified
    function setUpdateNotified(hash: string) { adapter.updateNotified = hash; }

    // How the launcher's Notificações list is grouped: "none" | "time" | "app"
    // (its filter bar, or Ctrl+G there)
    readonly property string notificationGroup: ["time", "app"].includes(adapter.notificationGroup) ? adapter.notificationGroup : "none"
    function setNotificationGroup(value: string) {
        if (["none", "time", "app"].includes(value)) adapter.notificationGroup = value;
    }

    // Weather (services/Weather.qml): the city and the unit, in ONE property
    // ({ name, region, country, lat, lon, unit: "c" | "f" }, as JSON)
    readonly property var weather: parsed(adapter.weather, {})
    // The city (null = none chosen: the clock panel shows no weather)
    readonly property var weatherPlace: weather.lat !== undefined ? weather : null
    readonly property string weatherUnit: weather.unit === "f" ? "f" : "c"

    // place: { name, region, country, lat, lon }, null = no city
    function setWeatherPlace(place) {
        const keep = { unit: weatherUnit };
        adapter.weather = JSON.stringify(place ? Object.assign(keep, {
            name: place.name, region: place.region ?? "", country: place.country ?? "",
            lat: place.lat, lon: place.lon
        }) : keep);
    }
    function setWeatherUnit(unit: string) {
        if (unit !== "c" && unit !== "f") return;
        adapter.weather = JSON.stringify(Object.assign({}, weather, { unit }));
    }

    function setLanguage(code: string) {
        if (I18n.languages.some(l => l.code === code)) adapter.language = code;
    }

    // "~/Imagens/" → "/home/you/Imagens"; "" if it isn't an absolute path
    function folderPath(path: string): string {
        path = path.trim();
        if (path === "~") path = Quickshell.env("HOME");
        if (path.startsWith("~/")) path = Quickshell.env("HOME") + path.slice(1);
        return path.startsWith("/") ? (path.replace(/\/+$/, "") || "/") : "";
    }
    // Only this folder (IPC setWallpaperDir)
    function setWallpaperDir(path: string) {
        const full = folderPath(path);
        if (full) adapter.wallpaperDirs = JSON.stringify([full]);
    }
    // One more folder; "" = ok, or what's wrong
    function addWallpaperDir(path: string): string {
        const full = folderPath(path);
        if (!full) return I18n.t("Use um caminho completo (/…) ou ~/…");
        if (wallpaperDirs.includes(full)) return I18n.t("Essa pasta já está na lista");
        adapter.wallpaperDirs = JSON.stringify(wallpaperDirs.concat([full]));
        return "";
    }
    function removeWallpaperDir(path: string) {
        adapter.wallpaperDirs = JSON.stringify(wallpaperDirs.filter(d => d !== path));
    }

    // The look's values (lookKeys) taken from an object: a theme, or this one
    // for the values in use. (QML's JavaScript has no Object.fromEntries.)
    function lookValues(from: var): var {
        const out = {};
        for (const k of lookKeys) out[k] = from[k];
        return out;
    }

    // Changes some of the look's values, keeping the others
    function setLook(changes: var) {
        const now = lookValues(root);
        adapter.look = JSON.stringify(Object.assign(now, changes));
    }

    // One of the text values (lookOptions: border, borderColor, texture, ..., buttons)
    function setLookValue(key: string, value: string): bool {
        if (!lookOptions[key]?.includes(value)) return false;
        setLook({ [key]: value });
        return true;
    }

    function setOpacity(value: real) {
        setLook({ opacity: Math.round(Math.max(minOpacity, Math.min(1, value)) * 100) / 100 });
    }

    function setRadius(px: real) {
        setLook({ radius: Math.round(Math.max(0, Math.min(maxRadius, px))) });
    }

    function setBlur(on: bool) {
        setLook({ blur: on });
    }

    function setTheme(name: string): bool {
        const t = allThemes.find(t => t.name === name);
        if (!t) return false;
        setLook(lookValues(t));
        return true;
    }

    // Saves the look in use as one of your themes. The same name again
    // (upper/lower case ignored) replaces that one. Returns its name
    // ("user:<label>"), or "" if the name is empty.
    function saveTheme(label: string): string {
        label = themeName(label);
        if (label === "") return "";
        addThemes([Object.assign(lookValues(root), { label })]);
        return "user:" + label;
    }

    // A theme's name as kept: spaces squeezed, at most maxThemeName characters
    function themeName(label: var): string {
        return typeof label === "string" ? label.replace(/\s+/g, " ").trim().slice(0, maxThemeName).trim() : "";
    }

    // Adds looks ({ label, radius, ... }) to your themes in ONE write: the same
    // name (upper/lower case ignored) replaces that one, wrong values become
    // the defaults, nameless ones are skipped. Returns how many went in.
    // (services/ThemeFile.qml imports with it.)
    function addThemes(looks: var): int {
        const list = userThemes.map(t => Object.assign(lookValues(t), { label: t.label }));
        let count = 0;
        for (const look of looks) {
            const label = themeName(look?.label);
            if (label === "") continue;
            const entry = Object.assign(lookValues(cleanLook(look)), { label });
            const at = list.findIndex(t => t.label.toLowerCase() === label.toLowerCase());
            if (at >= 0) list[at] = entry;
            else list.push(entry);
            count++;
        }
        if (count > 0) adapter.userThemes = JSON.stringify(list);
        return count;
    }

    function deleteTheme(name: string): bool {
        const rest = userThemes.filter(t => t.name !== name);
        if (rest.length === userThemes.length) return false;
        adapter.userThemes = JSON.stringify(rest.map(t => Object.assign(lookValues(t), { label: t.label })));
        return true;
    }

    // Each change writes the file, and the file is watched (editing it by hand
    // works); JsonStore ignores our own write's notice. (Still: prefer ONE
    // property per change — see positionProps.)
    JsonStore {
        path: Quickshell.statePath("preferences.json")

        JsonAdapter {
            id: adapter
            property string language: ""          // "" = the system's (systemLanguage)
            property string look: ""         // JSON: see look
            property string userThemes: ""   // JSON: see userThemes
            property int radius: 12          // before look (read until the first change)
            property string wallpaperDir: "/usr/share/wallpapers"   // before wallpaperDirs (read until the first change)
            property string wallpaperDirs: ""      // JSON list: see wallpaperDirs
            property real opacity: 1         // before look
            property string fontFamily: ""   // "" = defaultFont
            property int fontSize: 12
            property int idleLock: 10        // minutes, 0 = never
            property int idleScreenOff: 15
            property int idleSuspend: 0
            property string barPosition: "top"
            property string notificationPosition: "bottom-left"
            property string osdPosition: "bottom"
            property string launcherPosition: "center"
            property string launcherSize: ""       // "1100x620", "" = default
            property string weather: ""            // JSON: see weatherPlace
            property string barScreens: ""         // JSON: see barScreens
            property string notificationGroup: "none"
            property string terminal: ""
            property string appThemesOff: ""       // JSON list: see appThemesOff
            property bool updateCheck: true
            property string updateNotified: ""
            property string dock: ""               // JSON: see dockSaved
        }
    }

    // qs -c legshell ipc call preferences setLanguage en | setTheme glass | setRadius 8 | setTransparency 20
    //                         | setBlur false | setLook texture grain | listThemes | saveTheme Mine
    //                         | deleteTheme Mine | setFont "Open Sans"
    //                         | resetFont | listFonts | setFontSize 14 | setWallpaperDir ~/Imagens
    //                         | addWallpaperDir ~/Imagens | removeWallpaperDir /usr/share/wallpapers
    //                         | setPosition notifications top-right | setCustomPosition osd 800 120
    //                         | setLauncherSize 1100 600 | setLauncherList 45
    //                         | setBarShown DP-3 false | setBarPosition DP-3 bottom
    //                         | setBarWidget DP-3 tray false | moveBarWidget DP-3 clock left 0
    //                         | resetBarLayout DP-3 | setAppTheme kitty false | get
    IpcHandler {
        target: "preferences"

        function setLanguage(code: string): string {
            if (!I18n.languages.some(l => l.code === code))
                return `unknown language "${code}". Valid: ${I18n.languages.map(l => l.code).join(", ")}`;
            root.setLanguage(code);
            return "ok";
        }
        function setRadius(px: int): string {
            if (px < 0 || px > root.maxRadius) return `radius must be 0–${root.maxRadius} px`;
            root.setRadius(px);
            return "ok";
        }
        // A ready theme by its name, or one of yours by "user:<name>"
        function setTheme(name: string): string {
            if (!root.setTheme(name)) return `unknown theme "${name}". Valid: ${root.allThemes.map(t => t.name).join(", ")}`;
            return "ok";
        }
        function listThemes(): string {
            return root.allThemes.map(t => (t.name === root.theme ? "* " : "  ") + t.name).join("\n");
        }
        // Saves the look in use as your theme <name> (the same name replaces it)
        function saveTheme(name: string): string {
            const saved = root.saveTheme(name);
            return saved ? `saved as ${saved}` : "the name can't be empty";
        }
        function deleteTheme(name: string): string {
            if (!name.startsWith("user:")) name = "user:" + name;
            return root.deleteTheme(name) ? "ok" : `no theme of yours called "${name.slice(5)}"`;
        }
        function setBlur(on: bool): string {
            root.setBlur(on);
            return "ok";
        }
        // border none|thin|bold · borderColor outline|primary · texture none|grain|paper|dots
        // · textureStrength light|medium|strong · density compact|normal|spacious · shadow none|soft|strong
        // · buttons tinted|filled
        function setLook(key: string, value: string): string {
            if (!root.lookOptions[key]) return `unknown key "${key}". Valid: ${Object.keys(root.lookOptions).join(", ")}`;
            if (!root.setLookValue(key, value)) return `${key} must be one of: ${root.lookOptions[key].join(", ")}`;
            return "ok";
        }
        // Transparency in % (0 = solid, 70 = the most)
        function setTransparency(percent: int): string {
            const max = Math.round((1 - root.minOpacity) * 100);
            if (percent < 0 || percent > max) return `transparency must be 0–${max} %`;
            root.setOpacity(1 - percent / 100);
            return "ok";
        }
        // Only this folder (replaces the list)
        function setWallpaperDir(path: string): string {
            if (!root.folderPath(path)) return `use an absolute path or ~/... (got "${path}")`;
            root.setWallpaperDir(path);
            return "ok";
        }
        function addWallpaperDir(path: string): string {
            if (!root.folderPath(path)) return `use an absolute path or ~/... (got "${path}")`;
            if (root.wallpaperDirs.includes(root.folderPath(path))) return "already in the list";
            root.addWallpaperDir(path);
            return "ok";
        }
        function removeWallpaperDir(path: string): string {
            const full = root.folderPath(path);
            if (!root.wallpaperDirs.includes(full)) return `not in the list: ${root.wallpaperDirs.join(", ")}`;
            root.removeWallpaperDir(full);
            return "ok";
        }
        // Font family name, as listFonts shows it (quotes if it has spaces)
        function setFont(name: string): string {
            if (!root.setFont(name)) return `font "${name}" not installed (see: qs -c legshell ipc call preferences listFonts)`;
            return "ok";
        }
        function resetFont(): void { root.setFont(""); }
        // The "normal" text size, in px (small/large follow it)
        function setFontSize(px: int): string {
            if (px < root.minFontSize || px > root.maxFontSize) return `font size must be ${root.minFontSize}–${root.maxFontSize} px`;
            root.setFontSize(px);
            return "ok";
        }
        // Panel: bar | notifications | osd | launcher (the valid places are in the error)
        function setPosition(panel: string, value: string): string {
            if (!root.positionOptions[panel]) return `unknown panel "${panel}". Valid: ${Object.keys(root.positionOptions).join(", ")}`;
            if (value === "custom" && !root.customPosition(panel)) return `${panel} has no custom position yet (setCustomPosition, or drag it: qs -c legshell ipc call placement edit ${panel})`;
            if (!root.setPosition(panel, value)) return `invalid position for ${panel}. Valid: ${root.positionOptions[panel].join(", ")}`;
            return "ok";
        }
        // Top-left corner of the panel, in px from the monitor's top-left
        function setCustomPosition(panel: string, x: int, y: int): string {
            if (!root.placeable.includes(panel)) return `only ${root.placeable.join(", ")} have a custom position`;
            if (!root.setCustomPosition(panel, x, y)) return `x and y must be 0–16384`;
            return "ok";
        }
        // Launcher size in px (0 0 = the default)
        function setLauncherSize(width: int, height: int): string {
            if (!root.setLauncherSize(width, height, 0))
                return `width must be ≥ ${root.minLauncherWidth} and height ≥ ${root.minLauncherHeight} (or 0 = default)`;
            return "ok";
        }
        // How much of the launcher's width the list takes, in % (the preview gets the rest)
        function setLauncherList(percent: int): string {
            if (!root.setLauncherSize(root.launcherWidth, root.launcherHeight, percent))
                return `percent must be ${root.minLauncherList}–${root.maxLauncherList} (default ${root.defaultLauncherList})`;
            return "ok";
        }
        // The bar on one monitor (by its name: hyprctl monitors)
        function setBarShown(screen: string, shown: bool): string {
            if (!Quickshell.screens.some(s => s.name === screen)) return `no monitor "${screen}". Valid: ${Quickshell.screens.map(s => s.name).join(", ")}`;
            root.setBarShown(screen, shown);
            return "ok";
        }
        function setBarWidget(screen: string, widget: string, on: bool): string {
            if (!Quickshell.screens.some(s => s.name === screen)) return `no monitor "${screen}". Valid: ${Quickshell.screens.map(s => s.name).join(", ")}`;
            if (!root.setBarWidget(screen, widget, on)) return `unknown widget "${widget}". Valid: ${root.barWidgets.join(", ")}`;
            return "ok";
        }
        function setBarPosition(screen: string, position: string): string {
            if (!Quickshell.screens.some(s => s.name === screen)) return `no monitor "${screen}". Valid: ${Quickshell.screens.map(s => s.name).join(", ")}`;
            if (!root.setBarPosition(screen, position))
                return `position must be one of ${root.barPositionsOf(screen).join(", ")}` + (root.barStyleOf(screen) === "merged" ? "" : " (left / right: a merged bar only)");
            return "ok";
        }
        // classic | merged (the widgets at the ends, the apps in the middle)
        function setBarStyle(screen: string, style: string): string {
            if (!Quickshell.screens.some(s => s.name === screen)) return `no monitor "${screen}". Valid: ${Quickshell.screens.map(s => s.name).join(", ")}`;
            if (!root.setBarStyle(screen, style)) return `style must be one of ${root.barStyles.join(", ")}`;
            return "ok";
        }
        // Section: left | center | right (a merged bar: left | right); index: position in it (0 = first)
        function moveBarWidget(screen: string, widget: string, section: string, index: int): string {
            if (!Quickshell.screens.some(s => s.name === screen)) return `no monitor "${screen}". Valid: ${Quickshell.screens.map(s => s.name).join(", ")}`;
            if (!root.moveBarWidget(screen, widget, section, index))
                return `widget must be one of ${root.barWidgets.join(", ")}; section one of ${root.barSectionsOf(screen).join(", ")}`;
            return "ok";
        }
        function resetBarLayout(screen: string): void { root.resetBarLayout(screen); }
        function setAppTheme(app: string, on: bool): string {
            if (!root.setAppTheme(app, on)) return `unknown app "${app}". Valid: ${root.appThemeNames.join(", ")}`;
            return "ok";
        }
        function listFonts(): string {
            return root.fonts().map(f => (f === root.fontFamily ? "* " : "  ") + f).join("\n");
        }
        function get(): string {
            return `language: ${root.language}, theme: ${root.theme}, radius: ${root.radius}px, transparency: ${Math.round((1 - root.opacity) * 100)}%, blur: ${root.blur}, border: ${root.border} ${root.borderColor}, texture: ${root.texture} ${root.textureStrength}, density: ${root.density}, shadow: ${root.shadow}, buttons: ${root.buttons}, font: ${root.fontFamily} ${root.fontSize}px, wallpaperDirs: ${root.wallpaperDirs.join(" ")}, bar: ${root.barPosition}, notifications: ${root.positionText("notifications")}, osd: ${root.positionText("osd")}, launcher: ${root.positionText("launcher")} ${root.launcherWidth || "default"}×${root.launcherHeight || "default"}, list ${root.launcherList}%, barScreens: ${adapter.barScreens || "all default"}, app themes off: ${root.appThemesOff.join(" ") || "none"}`;
        }
    }
}
