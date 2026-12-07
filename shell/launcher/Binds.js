.pragma library

// Reads Hyprland's Lua binds (binds.lua) into a list for the launcher's
// "Atalhos" section (launcher/providers/ShortcutsProvider.qml).
// `hyprctl binds` can't be used: with the Lua config it only says
// "exec_cmd #6", not WHAT runs. So this reads the file itself, understanding
// what it uses: string variables (local or from variables.lua), "..", the
// digitCode(n) helper, a table + `for ... ipairs` loop of binds, and the
// "-- comment" above each group. Binds inside hl.define_submap are skipped
// (they repeat the normal ones).
//
// parse(bindsText, variablesText) → [{ keys, action, group, section }]

// ===== Lua expressions: "a" .. b .. digitCode(1) =====

// Splits at top-level separators (outside quotes, (), {}): "a, f(b, c)" → ["a", "f(b, c)"]
function splitTop(text, sep) {
    const parts = [];
    let depth = 0, quote = null, start = 0;
    for (let i = 0; i < text.length; i++) {
        const c = text[i];
        if (quote) { if (c === "\\") i++; else if (c === quote) quote = null; continue; }
        if (c === '"' || c === "'") quote = c;
        else if ("({[".includes(c)) depth++;
        else if (")}]".includes(c)) depth--;
        else if (depth === 0 && text.startsWith(sep, i)) {
            parts.push(text.slice(start, i).trim());
            start = i + sep.length;
            i += sep.length - 1;
        }
    }
    parts.push(text.slice(start).trim());
    return parts;
}

function evalExpr(expr, vars) {
    // a or b (legshell/variables.lua: X = X or "default"): the first one known
    const alternatives = splitTop(expr.trim(), " or ");
    if (alternatives.length > 1) {
        const known = alternatives.find(a => /^["']/.test(a) || a in vars);
        return evalExpr(known ?? alternatives[alternatives.length - 1], vars);
    }
    return splitTop(expr.trim(), "..").map(part => {
        const str = part.match(/^"((?:[^"\\]|\\.)*)"$|^'((?:[^'\\]|\\.)*)'$/);
        if (str) return str[1] ?? str[2];
        const digit = part.match(/^digitCode\((\d)\)$/);
        if (digit) return digit[1];
        if (/^-?\d+(\.\d+)?$/.test(part)) return part;
        if (part in vars) return vars[part];
        return part;   // unknown: its name ("MONITOR1"), still readable
    }).join("");
}

// { key = "value", other = 1 } → { key: "value", other: "1" }
function evalTable(text, vars) {
    const inner = text.trim().replace(/^\{/, "").replace(/\}$/, "");
    const out = {};
    for (const field of splitTop(inner, ",")) {
        const m = field.match(/^(\w+)\s*=\s*(.+)$/);
        if (m) out[m[1]] = evalExpr(m[2], vars);
    }
    return out;
}

// The line without its "-- comment" (a "--" inside quotes isn't one)
function stripComment(line) {
    let quote = null;
    for (let i = 0; i < line.length; i++) {
        const c = line[i];
        if (quote) { if (c === "\\") i++; else if (c === quote) quote = null; }
        else if (c === '"' || c === "'") quote = c;
        else if (c === "-" && line[i + 1] === "-") return line.slice(0, i).replace(/\s+$/, "");
    }
    return line;
}

function collectVars(text, vars) {
    for (const raw of text.split("\n")) {
        const line = stripComment(raw);
        const m = line.match(/^\s*(?:local\s+)?([A-Za-z_]\w*)\s*=\s*(.+?)\s*$/);
        if (m && !/^(function|\{)/.test(m[2])) vars[m[1]] = evalExpr(m[2], vars);
    }
    return vars;
}

// ===== Making it readable =====

const KEY_NAMES = {
    SUPER: "Super", SHIFT: "Shift", CONTROL: "Ctrl", CTRL: "Ctrl", ALT: "Alt",
    Return: "Enter", Escape: "Esc", period: ".", comma: ",", slash: "/", Space: "Espaço",
    mouse_up: "Roda ↑", mouse_down: "Roda ↓", "mouse:272": "Botão esquerdo", "mouse:273": "Botão direito",
    Right: "→", Left: "←", Up: "↑", Down: "↓", Print: "Print",
    XF86AudioRaiseVolume: "Volume +", XF86AudioLowerVolume: "Volume −", XF86AudioMute: "Mudo",
    XF86AudioMicMute: "Mudo do microfone", XF86AudioPlay: "Play", XF86AudioPause: "Pause",
    XF86AudioNext: "Próxima", XF86AudioPrev: "Anterior",
    XF86MonBrightnessUp: "Brilho +", XF86MonBrightnessDown: "Brilho −",
    Caps_Lock: "Caps Lock", Num_Lock: "Num Lock"
};

// "SUPER + SHIFT + code:10" → "Super + Shift + 1"
function prettyKeys(keys) {
    return keys.split("+").map(k => k.trim()).filter(k => k).map(k => {
        const code = k.match(/^code:(\d+)$/);
        if (code) { const n = parseInt(code[1]); return n >= 10 && n <= 19 ? String((n - 9) % 10) : k; }
        return KEY_NAMES[k] ?? (k.length === 1 ? k.toUpperCase() : k);
    }).join(" + ");
}

const DIRECTION = { r: "à direita", l: "à esquerda", u: "para cima", d: "para baixo" };
function workspaceName(w) {
    return { "m+1": "o próximo workspace", "m-1": "o workspace anterior", "e+1": "o próximo workspace",
             "e-1": "o workspace anterior", emptym: "um workspace vazio" }[w]
        ?? (w.startsWith("special:") ? `o scratchpad (${w.slice(8)})` : `o workspace ${w}`);
}

// hl.dsp.window.move({ direction = "l" }) → "Mover a janela à esquerda"
function describe(action, vars) {
    action = action.trim();
    if (/^function\b/.test(action)) {
        const call = action.match(/function\s*\(\)\s*(.+?)\s*end$/);
        const zoom = call?.[1].match(/zoom\w*\((-?[\d.]+)\)/i);
        if (zoom) return parseFloat(zoom[1]) > 0 ? "Zoom +" : "Zoom −";
        return call ? `Lua: ${call[1]}` : "Função Lua";
    }
    const m = action.match(/^hl\.dsp\.([\w.]+)\(([\s\S]*)\)$/);
    if (!m) return action;
    const fn = m[1], argText = m[2].trim();
    const args = argText.startsWith("{") ? evalTable(argText, vars) : null;
    const arg = !args && argText ? evalExpr(argText, vars) : "";

    if (fn === "exec_cmd") return describeCommand(arg);
    if (fn === "focus" && args?.direction) return `Foco ${DIRECTION[args.direction] ?? args.direction}`;
    if (fn === "focus" && args?.workspace) return `Ir para ${workspaceName(args.workspace)}`;
    if (fn === "focus" && args?.monitor) return `Foco no monitor ${args.monitor}`;
    if (fn === "window.move" && args?.direction) return `Mover a janela ${DIRECTION[args.direction] ?? args.direction}`;
    if (fn === "window.move" && args?.workspace) return `Mover a janela para ${workspaceName(args.workspace)}`;
    if (fn === "window.move" && args?.monitor) return `Mover a janela para o monitor ${args.monitor}`;
    const simple = {
        "window.close": "Fechar a janela", "window.float": "Alternar janela flutuante",
        "window.fullscreen": "Tela cheia", "window.cycle_next": "Próxima janela",
        "window.drag": "Arrastar a janela", "window.resize": "Redimensionar a janela",
        "workspace.toggle_special": `Mostrar/esconder o scratchpad${arg ? ` (${arg})` : ""}`,
        "submap": `Submapa: ${arg}`
    }[fn];
    if (simple) return simple;
    if (fn === "layout") return `Layout: ${arg}`;
    return `${fn}${arg ? ` ${arg}` : args ? " " + Object.entries(args).map(([k, v]) => `${k}=${v}`).join(" ") : ""}`;
}

// What a shell command does, in words where it's one of ours
const QS_ACTIONS = {
    "windows next": "Trocar de janela", "windows previous": "Trocar de janela (anterior)",
    "screenshot region": "Print (região / janela / tela)", "lock lock": "Bloquear a tela",
    "session toggle": "Menu de sessão", "volume up": "Aumentar o volume", "volume down": "Diminuir o volume",
    "volume toggleMute": "Mudo", "mic toggleMute": "Mudo do microfone", "media toggle": "Tocar / pausar",
    "media next": "Próxima música", "media previous": "Música anterior",
    "brightness up": "Aumentar o brilho", "brightness down": "Diminuir o brilho",
    "keyboard refresh": "Ler Caps/Num Lock (para o aviso da shell)"
};
const SECTIONS = {
    all: "Todos", apps: "Apps", clipboard: "Colar (clipboard)", emoji: "Colar (emojis)", notifications: "Notificações",
    hardware: "Sistema (hardware)", settings: "Sistema (configurações)", media: "Mídia"
};
function describeCommand(cmd) {
    const qs = cmd.match(/^qs (?:-c \S+ )?ipc call (.+)$/);   // (qs -c legshell ipc call ...)
    if (qs) {
        const section = qs[1].match(/^launcher toggleSection (\w+)$/);
        if (section) return `Launcher: ${SECTIONS[section[1]] ?? section[1]}`;
        return QS_ACTIONS[qs[1]] ?? `Shell: ${qs[1]}`;
    }
    const app = cmd.match(/^uwsm app -- (.+)$/);
    if (app) return `Abrir ${app[1]}`;
    if (/^hyprpicker\b/.test(cmd)) return "Seletor de cor (copia a cor)";
    if (cmd === "hyprctl kill") return "Fechar à força (clique na janela)";
    return cmd;
}

// ===== The file =====

function parse(bindsText, variablesText) {
    // LAUNCH (the binds' "start a program" prefix): shown as uwsm's, which
    // describeCommand turns into the app's name, unless the variables say otherwise
    const vars = collectVars(variablesText ?? "", { LAUNCH: "uwsm app -- " });
    collectVars(bindsText, vars);

    const lines = bindsText.split("\n");
    const tables = {};       // name → [[expr, expr], ...]
    const out = [];
    let section = "", group = "";
    let inSubmap = 0, tableName = null, loop = null, prevComment = false;

    function addBind(callArgs, extraVars) {
        const v = Object.assign({}, vars, extraVars);
        const [keyExpr, action] = splitTop(callArgs, ",");
        if (!keyExpr || !action) return;
        out.push({ keys: prettyKeys(evalExpr(keyExpr, v)), action: describe(action, v), group, section });
    }

    for (const raw of lines) {
        const line = raw.trim();

        // ---- SECTION ----  /  -- group comment
        if (/^-{3,}$/.test(line)) continue;
        const sec = line.match(/^-{3,}\s*(.+?)\s*-{3,}$/);
        if (sec) { section = sec[1]; group = ""; continue; }
        // A comment block names the group: its first line ("-- Change focus")
        const comment = line.match(/^--\s*(.*)$/);
        if (comment) {
            // Only its first clause: "Caps / Num Lock: the key still..." → "Caps / Num Lock"
            if (!prevComment && comment[1]) group = comment[1].split(/[:.;(]/)[0].trim().slice(0, 48);
            prevComment = true;
            continue;
        }
        prevComment = false;

        // Inside hl.define_submap(...): skipped
        if (/^hl\.define_submap\(/.test(line)) { inSubmap = 1; continue; }
        if (inSubmap) { if (/^end\)/.test(line)) { inSubmap = 0; group = ""; } continue; }

        // local launcherTabs = { { a, "b" }, ... }
        const tableStart = line.match(/^(?:local\s+)?(\w+)\s*=\s*\{\s*$/);
        if (tableStart) { tableName = tableStart[1]; tables[tableName] = []; continue; }
        if (tableName) {
            if (/^\}/.test(line)) { tableName = null; continue; }
            const row = line.match(/^\{(.*)\},?$/);
            if (row) tables[tableName].push(splitTop(row[1], ","));
            continue;
        }

        // for _, tab in ipairs(launcherTabs) do ... end
        const loopStart = line.match(/^for\s+_\s*,\s*(\w+)\s+in\s+ipairs\((\w+)\)\s+do$/);
        if (loopStart) { loop = { name: loopStart[1], table: loopStart[2], body: [] }; continue; }
        if (loop) {
            if (/^end$/.test(line)) {
                for (const row of tables[loop.table] ?? []) {
                    const extra = {};
                    row.forEach((expr, i) => extra[`${loop.name}[${i + 1}]`] = evalExpr(expr, vars));
                    for (const b of loop.body) addBind(b, extra);
                }
                loop = null;
            } else {
                const b = line.match(/^hl\.bind\((.*)\)\s*(--.*)?$/);
                if (b) loop.body.push(b[1]);
            }
            continue;
        }

        const bind = line.match(/^hl\.bind\((.*)\)\s*(--.*)?$/);
        if (bind) addBind(bind[1], {});
    }
    return out;
}
