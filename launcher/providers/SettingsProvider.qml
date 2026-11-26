import Quickshell
import QtQuick
import qs.config
import qs.launcher
import qs.services
import qs.theme

// "Configurações" section: the shell's OWN settings (not the computer's —
// that's the Hardware section).
//   Aparência  rounded corners (and, later, transparency)
//   Tema       color source (palette / wallpaper), dark / light, matugen style, palette list
//   Wallpaper  pick an image from Preferences.wallpaperDir
//   Idioma     interface language
//
// Same page machinery as Hardware (launcher/PagedProvider.qml).
PagedProvider {
    id: root

    key: "settings"
    name: I18n.t("Configurações")
    icon: "settings"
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
                subtitle: I18n.t("Cantos") + " · " + I18n.t("%1 px", Preferences.radius)
                    + " · " + I18n.t("Transparência") + " " + Math.round((1 - Preferences.opacity) * 100) + "%",
                icon: "square-round-corner",
                words: "cantos arredondados raio radius corners transparencia"
            },
            {
                key: "settings:theme",
                kind: "theme",
                title: I18n.t("Tema"),
                subtitle: [
                    scheme.source === "wallpaper" ? I18n.t("Wallpaper") : scheme.palette,
                    scheme.mode === "dark" ? I18n.t("Escuro") : I18n.t("Claro")
                ].join(" · "),
                icon: "palette",
                words: "cores paleta theme colors escuro claro dark light matugen " + ColorScheme.palettes.join(" ")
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
                key: "settings:language",
                kind: "language",
                title: I18n.t("Idioma"),
                subtitle: I18n.languages.find(l => l.code === Preferences.language)?.name ?? "",
                icon: "languages",
                words: "lingua language portugues english ingles"
            }
        ];

        return categories
            .filter(c => !query || normalize([c.title, c.subtitle, c.words].join(" ")).includes(query))
            .map(c => Object.assign(c, { provider: root }));
    }

    // ===== Pages =====
    function rows(kind: string): var {
        switch (kind) {
        case "appearance": return appearanceRows();
        case "theme": return themeRows();
        case "wallpaper": return wallpaperRows();
        case "language": return languageRows();
        }
        return [];
    }

    // --- Aparência ---
    function appearanceRows(): var {
        return [
            { key: "label:corners", type: "label", title: I18n.t("Cantos arredondados") },
            { key: "radius", type: "radius" },
            { key: "label:transparency", type: "label", title: I18n.t("Transparência") },
            { key: "opacity", type: "opacity" }
        ];
    }

    // --- Tema ---
    readonly property var matugenSchemes: [
        "scheme-tonal-spot", "scheme-content", "scheme-expressive", "scheme-fidelity",
        "scheme-fruit-salad", "scheme-monochrome", "scheme-neutral", "scheme-rainbow", "scheme-vibrant"
    ]

    function themeRows(): var {
        const s = ColorScheme.settings;
        const list = [
            {
                key: "choice:source", type: "choice", kind: "source", icon: "wand-sparkles",
                title: I18n.t("Fonte das cores"),
                current: s.source,
                options: [{ value: "palette", label: I18n.t("Paleta") }, { value: "wallpaper", label: I18n.t("Wallpaper") }]
            },
            {
                key: "choice:mode", type: "choice", kind: "mode", icon: "sun-moon",
                title: I18n.t("Modo"),
                current: s.mode,
                options: [{ value: "dark", label: I18n.t("Escuro") }, { value: "light", label: I18n.t("Claro") }]
            }
        ];

        if (s.source === "wallpaper") {
            list.push({
                key: "choice:scheme", type: "choice", kind: "scheme", icon: "blend",
                title: I18n.t("Estilo do matugen"),
                current: s.scheme,
                // "scheme-tonal-spot" → "tonal spot"
                options: matugenSchemes.map(v => ({ value: v, label: v.replace("scheme-", "").replace("-", " ") }))
            });
            const note = ColorScheme.generating ? I18n.t("Gerando cores…")
                : ColorScheme.lastError.includes("not installed") ? I18n.t("Precisa do matugen: sudo pacman -S matugen")
                : ColorScheme.lastError;
            if (note) list.push({ key: "note:matugen", type: "note", title: note });
        }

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

    // --- Idioma ---
    function languageRows(): var {
        return I18n.languages.map(l => ({
            key: "language:" + l.code, type: "action", kind: "language", code: l.code,
            icon: Preferences.language === l.code ? "circle-check" : "languages",
            title: l.name,
            subtitle: Preferences.language === l.code ? I18n.t("em uso") : "",
            hint: ""
        }));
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
        case "action":
            if (row.kind === "language") Preferences.setLanguage(row.code);
            break;
        }
        return true;
    }

    function adjustRow(row, step: int) {
        if (!row) return;
        if (row.type === "choice") stepChoice(row, step);
        else if (row.type === "radius") Preferences.setRadius(Preferences.radius + step * 2);
        // ⇧→ = MORE transparent (the slider shows transparency, not opacity)
        else if (row.type === "opacity") Preferences.setOpacity(Preferences.opacity - step * 0.05);
    }

    // Moves a "choice" row to the previous/next option (wrapping around).
    function stepChoice(row, step: int) {
        const values = row.options.map(o => o.value);
        const next = values[(values.indexOf(row.current) + step + values.length) % values.length];
        setChoice(row.kind, next);
    }

    function setChoice(kind: string, value: string) {
        ColorScheme.settings[kind] = value;   // kind = "source" | "mode" | "scheme"
    }

    // Read the wallpaper folder when the launcher opens (it may have changed).
    Connections {
        target: Launcher
        function onOpenChanged() {
            if (Launcher.open) Wallpapers.refresh();
        }
    }
}
