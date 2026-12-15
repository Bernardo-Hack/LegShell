pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import "AppTemplates.js" as Templates

// Your own palettes (Configurações → Aparência → Paletas): files in
// ColorScheme.userPaletteDir, in the same format as the ready ones, so they
// are listed, picked and read the same way (ColorScheme.qml).
//
//   create("#7c6cff")      matugen makes a whole palette (dark AND light) from
//                          that color, in the matugen style picked on the page;
//                          saved as "Minha paleta" (2, 3...) and put in use
//   setBase("#...")        the palette in use made again from another color
//                          (its colors edited by hand are replaced)
//   setColor(name, "#...") one color of the palette in use, in the mode in
//                          use (dark or light): shows at once
//   rename(label) / remove()
//
// The terminal colors in the file are made from the palette's own colors
// (Templates.terminalFrom), again after each change.
// The file also keeps, under "legshell", the color and style it came from.
// busy / error: the last matugen run, shown on the page.
Singleton {
    id: root

    readonly property string active: ColorScheme.settings.source === "palette"
        && ColorScheme.isUserPalette(ColorScheme.settings.palette) ? ColorScheme.settings.palette : ""
    readonly property string base: ColorScheme.paletteData?.legshell?.base ?? ""
    readonly property int maxName: 32
    property string error: ""
    readonly property bool busy: matugen.running

    // A palette name as kept: no "/" (it's a file name), spaces squeezed
    function cleanName(label: string): string {
        return label.replace(/[\/\\\\]/g, " ").replace(/\s+/g, " ").trim().slice(0, maxName).trim();
    }

    function exists(label: string): bool {
        return ColorScheme.userPalettes.some(p => p.slice(5).toLowerCase() === label.toLowerCase());
    }

    // "Minha paleta", "Minha paleta 2"...
    function freeName(): string {
        const first = I18n.t("Minha paleta");
        if (!exists(first)) return first;
        for (let i = 2; ; i++)
            if (!exists(`${first} ${i}`)) return `${first} ${i}`;
    }

    // "primaryText" → "mOnPrimary" (the file's names: ColorScheme.fromNoctalia)
    function fileKey(name: string): string {
        const cap = s => s[0].toUpperCase() + s.slice(1);
        return name.endsWith("Text") ? "mOn" + cap(name.slice(0, -4)) : "m" + cap(name);
    }

    // One mode's part of the file, from our colors, with its terminal colors
    function modeData(colors: var, dark: bool): var {
        const out = {};
        for (const name of ColorScheme.names)
            out[fileKey(name)] = colors[name] ?? ColorScheme.fallback[name];
        out.terminal = Templates.terminalFrom(colors, dark);
        return out;
    }

    // Writes the file, then (if given) runs done(). One write at a time: a
    // write asked for meanwhile waits (several colors changed in a row).
    property var queue: []
    function write(label: string, data: var, done: var) {
        queue = queue.concat([{ label, text: JSON.stringify(data, null, 2), done: done ?? null }]);
        if (!writer.running) writeNext();
    }
    function writeNext() {
        if (queue.length === 0) return;
        const job = queue[0];
        queue = queue.slice(1);
        writer.done = job.done;
        writer.command = ["sh", "-c", 'mkdir -p "$(dirname "$2")" && printf "%s\\n" "$1" > "$2.tmp" && mv "$2.tmp" "$2"',
            "sh", job.text, `${ColorScheme.userPaletteDir}/${job.label}.json`];
        writer.running = true;
    }

    Process {
        id: writer
        property var done: null
        onExited: code => {
            if (code !== 0) root.error = I18n.t("Não deu para gravar a paleta");
            else if (done) done();
            done = null;
            root.writeNext();
        }
    }

    // ===== From a color (matugen) =====
    function generate(color: string, label: string) {
        if (!ColorScheme.validColor(color)) {
            error = I18n.t("Cor inválida (use #rrggbb)");
            return;
        }
        error = "";
        matugen.label = label;
        matugen.color = color.slice(0, 7).toLowerCase();
        matugen.scheme = ColorScheme.settings.scheme;
        matugen.command = ["matugen", "color", "hex", matugen.color, "--json", "hex", "--dry-run", "-t", matugen.scheme];
        matugen.running = true;
    }

    function create(color: string) { generate(color, freeName()); }
    function setBase(color: string) { if (active) generate(color, active.slice(5)); }

    Process {
        id: matugen
        property string label: ""
        property string color: ""
        property string scheme: ""
        stdout: StdioCollector { id: out }
        stderr: StdioCollector { id: err }
        onExited: code => {
            let json = null;
            try { json = code === 0 ? JSON.parse(out.text) : null; } catch (e) {}
            if (!json) {
                root.error = I18n.t("O matugen falhou: %1", err.text.trim().split("\n").pop() || code);
                return;
            }
            const name = "user:" + label;
            root.write(label, {
                legshell: { base: color, scheme: scheme },
                dark: root.modeData(ColorScheme.fromMatugen(json, "dark"), true),
                light: root.modeData(ColorScheme.fromMatugen(json, "light"), false)
            }, () => {
                ColorScheme.settings.palette = name;
                ColorScheme.settings.source = "palette";
            });
        }
    }

    // ===== Editing the one in use =====
    // name: one of ColorScheme.names; applies to the mode in use only
    function setColor(name: string, value: string): string {
        if (!active) return "no palette of yours in use";
        if (!ColorScheme.names.includes(name)) return `unknown color "${name}"`;
        if (!ColorScheme.validColor(value)) return I18n.t("Cor inválida (use #rrggbb)");
        const mode = ColorScheme.settings.mode;
        const data = JSON.parse(JSON.stringify(ColorScheme.paletteData ?? {}));
        const colors = Object.assign({}, ColorScheme.fallback, ColorScheme.fromNoctalia(data[mode]), { [name]: value.toLowerCase() });
        data[mode] = modeData(colors, mode === "dark");
        ColorScheme.paletteData = data;    // shows now; the file follows
        write(active.slice(5), data);
        return "";
    }

    function rename(label: string): string {
        if (!active) return "no palette of yours in use";
        label = cleanName(label);
        const old = active.slice(5);
        if (label === "") return I18n.t("Digite um nome para a paleta");
        if (label === old) return "";
        if (label.toLowerCase() !== old.toLowerCase() && exists(label)) return I18n.t("Já existe uma paleta com esse nome");
        // The new file first, then switch to it, then the old one goes
        write(label, ColorScheme.paletteData, () => {
            ColorScheme.settings.palette = "user:" + label;
            remover.command = ["rm", "-f", `${ColorScheme.userPaletteDir}/${old}.json`];
            remover.running = true;
        });
        return "";
    }

    // Deletes the palette in use and goes back to the default one
    function remove() {
        if (!active) return;
        const file = ColorScheme.palettePath(active);
        ColorScheme.settings.palette = ColorScheme.defaultPalette;
        remover.command = ["rm", "-f", file];
        remover.running = true;
    }

    Process { id: remover }

    // qs -c legshell ipc call palettes create "#7c6cff" | setColor primary "#ff5555"
    //                                  | setBase "#..." | rename "Name" | remove
    IpcHandler {
        target: "palettes"
        function create(color: string): string {
            if (!ColorScheme.validColor(color)) return "invalid color (use #rrggbb)";
            root.create(color);
            return "ok";
        }
        function setBase(color: string): string {
            if (!root.active) return "no palette of yours in use";
            if (!ColorScheme.validColor(color)) return "invalid color (use #rrggbb)";
            root.setBase(color);
            return "ok";
        }
        function setColor(name: string, value: string): string { return root.setColor(name, value) || "ok"; }
        function rename(label: string): string { return root.rename(label) || "ok"; }
        function remove(): string {
            if (!root.active) return "no palette of yours in use";
            root.remove();
            return "ok";
        }
    }
}
