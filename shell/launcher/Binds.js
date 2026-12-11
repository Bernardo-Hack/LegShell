.pragma library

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
    const alternatives = splitTop(expr.trim(), " or ");
    if (alternatives.length > 1) {
        const known = alternatives.find(a => /^["']/.test(a) || a in vars);
        return evalExpr(known ?? alternatives[alternatives.length - 1], vars);
    }
    return splitTop(expr.trim(), "..").map(part => {
        const str = part.match(/^"((?:[^"\\]|\\.)*)"$|^'((?:[^'\\]|\\.)*)'$/);
        if (str) return str[1] ?? str[2];
        const long = part.match(/^\[(=*)\[([\s\S]*)\]\1\]$/);
        if (long) return long[2];
        const digit = part.match(/^digitCode\((\d)\)$/);
        if (digit) return digit[1];
        if (/^-?\d+(\.\d+)?$/.test(part)) return part;
        if (part in vars) return vars[part];
        return part;
    }).join("");
}

function evalTable(text, vars) {
    const inner = text.trim().replace(/^\{/, "").replace(/\}$/, "");
    const out = {};
    for (const field of splitTop(inner, ",")) {
        const m = field.match(/^(\w+)\s*=\s*(.+)$/);
        if (m) out[m[1]] = evalExpr(m[2], vars);
    }
    return out;
}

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

function collectVars(text, vars, monitors) {
    for (const raw of text.split("\n")) {
        const line = stripComment(raw);
        const m = line.match(/^\s*(?:local\s+)?([A-Za-z_]\w*)\s*=\s*(.+?)\s*$/);
        if (!m || /^(function|\{)/.test(m[2])) continue;
        const n = m[1].match(/^MONITOR(\d+)$/);
        const live = n && !/^(["'])[^"']*\1$/.test(m[2]) ? monitors?.[n[1] - 1] : undefined;
        vars[m[1]] = live ?? evalExpr(m[2], vars);
    }
    return vars;
}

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

const QS_ACTIONS = {
    "windows next": "Trocar de janela", "windows previous": "Trocar de janela (anterior)",
    "screenshot region": "Print (região / janela / tela)", "lock lock": "Bloquear a tela",
    "session toggle": "Menu de sessão", "volume up": "Aumentar o volume", "volume down": "Diminuir o volume",
    "volume toggleMute": "Mudo", "mic toggleMute": "Mudo do microfone", "media toggle": "Tocar / pausar",
    "media next": "Próxima música", "media previous": "Música anterior",
    "brightness up": "Aumentar o brilho", "brightness down": "Diminuir o brilho",
    "keyboard refresh": "Ler Caps/Num Lock (para o aviso da shell)",
    "launcher toggle": "Launcher: Todos (aberto: fecha)"
};
const SECTIONS = {
    all: "Todos", apps: "Apps", clipboard: "Colar (clipboard)", emoji: "Colar (emojis)", notifications: "Notificações",
    hardware: "Sistema (hardware)", settings: "Sistema (configurações)", media: "Mídia"
};
function describeCommand(cmd) {
    const qs = cmd.match(/^qs (?:-c \S+ )?ipc call (.+)$/);
    if (qs) {
        const section = qs[1].match(/^launcher toggleSection (\w+)$/);
        if (section) return `Launcher: ${SECTIONS[section[1]] ?? section[1]}`;
        return QS_ACTIONS[qs[1]] ?? `Shell: ${qs[1]}`;
    }
    const app = cmd.match(/^(?:uwsm app -- |sh -c '[^']*\buwsm app\b[^']*' sh )(.+)$/);
    if (app) return `Abrir ${app[1]}`;
    if (/^hyprpicker\b/.test(cmd)) return "Seletor de cor (copia a cor)";
    if (cmd === "hyprctl kill") return "Fechar à força (clique na janela)";
    return cmd;
}

function codeOf(line) {
    let quote = null, depth = 0;
    for (let i = 0; i < line.length; i++) {
        const c = line[i];
        if (quote) {
            if (c === "\\") i++;
            else if (c === quote) quote = null;
        } else if (c === '"' || c === "'") quote = c;
        else if (c === "-" && line[i + 1] === "-") return { code: line.slice(0, i).trim(), depth };
        else if (c === "(") depth++;
        else if (c === ")") depth--;
    }
    return { code: line.trim(), depth };
}

function joinCalls(text) {
    const out = [];
    let call = null, depth = 0;
    for (const raw of text.split("\n")) {
        if (call === null) {
            const first = codeOf(raw);
            if (/^hl\.bind\(/.test(first.code) && first.depth > 0) {
                call = first.code;
                depth = first.depth;
            } else {
                out.push(raw);
            }
            continue;
        }
        const part = codeOf(raw);
        if (!part.code) continue;
        call += (call.endsWith("(") || part.code.startsWith(")") ? "" : " ") + part.code;
        depth += part.depth;
        if (depth <= 0) { out.push(call); call = null; }
    }
    if (call !== null) out.push(call);
    return out;
}

function parse(bindsText, variablesText, monitors) {
    const vars = collectVars(variablesText ?? "", { LAUNCH: "uwsm app -- " }, monitors);
    collectVars(bindsText, vars);

    const lines = joinCalls(bindsText);
    const tables = {};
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

        if (/^-{3,}$/.test(line)) continue;
        const sec = line.match(/^-{3,}\s*(.+?)\s*-{3,}$/);
        if (sec) { section = sec[1]; group = ""; continue; }
        const comment = line.match(/^--\s*(.*)$/);
        if (comment) {
            if (!prevComment && comment[1]) group = comment[1].split(/[:.;(]/)[0].trim().slice(0, 48);
            prevComment = true;
            continue;
        }
        prevComment = false;

        if (/^hl\.define_submap\(/.test(line)) { inSubmap = 1; continue; }
        if (inSubmap) { if (/^end\)/.test(line)) { inSubmap = 0; group = ""; } continue; }

        const tableStart = line.match(/^(?:local\s+)?(\w+)\s*=\s*\{\s*$/);
        if (tableStart) { tableName = tableStart[1]; tables[tableName] = []; continue; }
        if (tableName) {
            if (/^\}/.test(line)) { tableName = null; continue; }
            const row = stripComment(line).match(/^\{(.*)\},?$/);
            if (row) tables[tableName].push(splitTop(row[1], ","));
            continue;
        }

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
