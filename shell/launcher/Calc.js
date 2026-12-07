.pragma library

const FUNCTIONS = {
    sqrt: Math.sqrt, raiz: Math.sqrt, abs: Math.abs, round: Math.round, arred: Math.round,
    floor: Math.floor, ceil: Math.ceil, ln: Math.log, log: Math.log10,
    sin: Math.sin, sen: Math.sin, cos: Math.cos, tan: Math.tan, tg: Math.tan,
    asin: Math.asin, acos: Math.acos, atan: Math.atan, exp: Math.exp
};
const CONSTANTS = { pi: Math.PI, "π": Math.PI, e: Math.E };

function tokenize(text) {
    const s = text.toLowerCase().replace(/\s+/g, " ").trim();
    const tokens = [];
    let i = 0;
    while (i < s.length) {
        const c = s[i];
        if (c === " ") { i++; continue; }
        const num = s.slice(i).match(/^(\d+(?:[.,]\d{3})*(?:[.,]\d+)?|[.,]\d+)/);
        if (num) {
            let n = num[0];
            const lastSep = Math.max(n.lastIndexOf(","), n.lastIndexOf("."));
            if ((n.match(/[.,]/g) ?? []).length > 1) n = n.slice(0, lastSep).replace(/[.,]/g, "") + "." + n.slice(lastSep + 1);
            else n = n.replace(",", ".");
            tokens.push({ t: "num", v: parseFloat(n) });
            i += num[0].length;
            continue;
        }
        const word = s.slice(i).match(/^[a-zπ]+/);
        if (word) {
            const w = word[0];
            if (w === "de" || w === "of") tokens.push({ t: "op", v: "of" });
            else if (w === "x") tokens.push({ t: "op", v: "*" });
            else if (w in CONSTANTS) tokens.push({ t: "num", v: CONSTANTS[w], constant: true });
            else if (w in FUNCTIONS) tokens.push({ t: "fn", v: w });
            else return null;
            i += w.length;
            continue;
        }
        const op = { "+": "+", "-": "-", "−": "-", "*": "*", "×": "*", "·": "*", "/": "/", "÷": "/",
                     "^": "^", "%": "%", "(": "(", ")": ")" }[c];
        if (!op) return null;
        tokens.push({ t: "op", v: op });
        i++;
    }
    return tokens;
}

function parse(tokens) {
    let pos = 0;
    const peek = () => tokens[pos];
    const isOp = v => peek()?.t === "op" && peek().v === v;

    function primary() {
        const tok = peek();
        if (!tok) throw "end";
        if (tok.t === "num") { pos++; return { v: tok.v, pct: false }; }
        if (tok.t === "fn") {
            pos++;
            const arg = isOp("(") ? primary() : power();
            return { v: FUNCTIONS[tok.v](arg.v), pct: false };
        }
        if (isOp("(")) {
            pos++;
            const inner = expr();
            if (!isOp(")")) throw "paren";
            pos++;
            return { v: inner.v, pct: false };
        }
        throw "unexpected";
    }
    function postfix() {
        let r = primary();
        while (isOp("%")) { pos++; r = { v: r.v / 100, pct: true }; }
        return r;
    }
    function power() {
        const base = postfix();
        if (isOp("^")) { pos++; const exp = unary(); return { v: Math.pow(base.v, exp.v), pct: false }; }
        return base;
    }
    function unary() {
        if (isOp("-")) { pos++; const r = unary(); return { v: -r.v, pct: r.pct }; }
        if (isOp("+")) { pos++; return unary(); }
        return power();
    }
    function term() {
        let left = unary();
        while (isOp("*") || isOp("/") || isOp("of") || peek()?.t === "fn" || isOp("(") || peek()?.constant) {
            const op = peek().t === "op" && peek().v !== "(" ? peek().v : "*";
            if (peek().t === "op" && peek().v !== "(") pos++;
            const right = unary();
            left = { v: op === "/" ? left.v / right.v : left.v * right.v, pct: false };
        }
        return left;
    }
    function expr() {
        let left = term();
        while (isOp("+") || isOp("-")) {
            const op = peek().v;
            pos++;
            const right = term();
            const amount = right.pct ? left.v * right.v : right.v;
            left = { v: op === "+" ? left.v + amount : left.v - amount, pct: false };
        }
        return left;
    }

    const result = expr();
    if (pos !== tokens.length) throw "leftover";
    return result.v;
}

function evaluate(text) {
    if (!text || !/[\d)]/.test(text) && !/\b(pi|e)\b|π/i.test(text)) return null;
    const tokens = tokenize(text);
    if (!tokens || tokens.length === 0) return null;
    const hasMath = tokens.some(t => t.t === "fn" || t.constant || (t.t === "op" && t.v !== "(" && t.v !== ")"));
    if (!hasMath) return null;
    try {
        const v = parse(tokens);
        return Number.isFinite(v) ? v : null;
    } catch (e) {
        return null;
    }
}

const UNITS = {
    mm: ["length", 0.001], cm: ["length", 0.01], m: ["length", 1], km: ["length", 1000],
    "in": ["length", 0.0254], pol: ["length", 0.0254], polegada: ["length", 0.0254], polegadas: ["length", 0.0254],
    inch: ["length", 0.0254], inches: ["length", 0.0254],
    ft: ["length", 0.3048], "pé": ["length", 0.3048], "pés": ["length", 0.3048], pe: ["length", 0.3048], pes: ["length", 0.3048],
    feet: ["length", 0.3048], foot: ["length", 0.3048],
    yd: ["length", 0.9144], jarda: ["length", 0.9144], jardas: ["length", 0.9144],
    mi: ["length", 1609.344], milha: ["length", 1609.344], milhas: ["length", 1609.344], mile: ["length", 1609.344], miles: ["length", 1609.344],
    mg: ["mass", 0.001], g: ["mass", 1], kg: ["mass", 1000], t: ["mass", 1e6], ton: ["mass", 1e6], tonelada: ["mass", 1e6], toneladas: ["mass", 1e6],
    lb: ["mass", 453.59237], lbs: ["mass", 453.59237], libra: ["mass", 453.59237], libras: ["mass", 453.59237],
    oz: ["mass", 28.349523125], "onça": ["mass", 28.349523125], "onças": ["mass", 28.349523125],
    ms: ["time", 0.001], s: ["time", 1], seg: ["time", 1], sec: ["time", 1], segundo: ["time", 1], segundos: ["time", 1],
    min: ["time", 60], minuto: ["time", 60], minutos: ["time", 60], minute: ["time", 60], minutes: ["time", 60],
    h: ["time", 3600], hr: ["time", 3600], hora: ["time", 3600], horas: ["time", 3600], hour: ["time", 3600], hours: ["time", 3600],
    d: ["time", 86400], dia: ["time", 86400], dias: ["time", 86400], day: ["time", 86400], days: ["time", 86400],
    sem: ["time", 604800], semana: ["time", 604800], semanas: ["time", 604800], week: ["time", 604800], weeks: ["time", 604800],
    ano: ["time", 31557600], anos: ["time", 31557600], year: ["time", 31557600], years: ["time", 31557600],
    b: ["data", 1], byte: ["data", 1], bytes: ["data", 1], bit: ["data", 0.125], bits: ["data", 0.125],
    kb: ["data", 1e3], mb: ["data", 1e6], gb: ["data", 1e9], tb: ["data", 1e12],
    kib: ["data", 1024], mib: ["data", 1024 ** 2], gib: ["data", 1024 ** 3], tib: ["data", 1024 ** 4],
    "m/s": ["speed", 1], "km/h": ["speed", 1 / 3.6], kmh: ["speed", 1 / 3.6], mph: ["speed", 0.44704],
    kn: ["speed", 0.514444], "nó": ["speed", 0.514444], "nós": ["speed", 0.514444], knot: ["speed", 0.514444], knots: ["speed", 0.514444],
    ml: ["volume", 0.001], l: ["volume", 1], litro: ["volume", 1], litros: ["volume", 1], liter: ["volume", 1], liters: ["volume", 1],
    gal: ["volume", 3.785411784], "galão": ["volume", 3.785411784], "galões": ["volume", 3.785411784], gallon: ["volume", 3.785411784], gallons: ["volume", 3.785411784],
    m3: ["volume", 1000], "m³": ["volume", 1000],
    m2: ["area", 1], "m²": ["area", 1], km2: ["area", 1e6], "km²": ["area", 1e6], ha: ["area", 1e4], hectare: ["area", 1e4], hectares: ["area", 1e4],
    acre: ["area", 4046.8564224], acres: ["area", 4046.8564224], ft2: ["area", 0.09290304], "ft²": ["area", 0.09290304]
};
const TEMPS = {
    c: "C", "°c": "C", celsius: "C",
    f: "F", "°f": "F", fahrenheit: "F",
    k: "K", kelvin: "K"
};
const TEMP_TO_C = { C: v => v, F: v => (v - 32) * 5 / 9, K: v => v - 273.15 };
const TEMP_FROM_C = { C: v => v, F: v => v * 9 / 5 + 32, K: v => v + 273.15 };
const TEMP_LABEL = { C: "°C", F: "°F", K: "K" };

const LABELS = { kib: "KiB", mib: "MiB", gib: "GiB", tib: "TiB", kb: "KB", mb: "MB", gb: "GB", tb: "TB", b: "B",
                 "km/h": "km/h", kmh: "km/h", m2: "m²", km2: "km²", m3: "m³", ft2: "ft²" };

function convert(text) {
    if (!text) return null;
    const m = text.trim().match(/^(.+?)\s*(°?[a-zA-Zçãõéêíóúµ²³/]+[23²³]?)\s+(?:em|in|to|para|->|→)\s+(°?[a-zA-Zçãõéêíóúµ²³/]+[23²³]?)$/);
    if (!m) return null;
    const amountText = m[1].replace(/\s+$/, "");
    const from = m[2].toLowerCase();
    const to = m[3].toLowerCase();

    const tokens = tokenize(amountText);
    if (!tokens || tokens.length === 0) return null;
    let amount;
    try { amount = parse(tokens); } catch (e) { return null; }
    if (!Number.isFinite(amount)) return null;

    if (from in TEMPS && to in TEMPS) {
        const c = TEMP_TO_C[TEMPS[from]](amount);
        return { value: TEMP_FROM_C[TEMPS[to]](c), unit: TEMP_LABEL[TEMPS[to]] };
    }
    const a = UNITS[from];
    const b = UNITS[to];
    if (!a || !b || a[0] !== b[0]) return null;
    return { value: amount * a[1] / b[1], unit: LABELS[to] ?? m[3] };
}

function format(value, language, decimals) {
    const places = decimals ?? 10;
    const rounded = Math.round(value * 10 ** places) / 10 ** places;
    const [int, frac] = Math.abs(rounded).toString().includes("e")
        ? [Math.abs(rounded).toString(), ""]
        : Math.abs(rounded).toFixed(places).replace(/0+$/, "").replace(/\.$/, "").split(".");
    const groups = int.replace(/\B(?=(\d{3})+(?!\d))/g, language === "en" ? "," : ".");
    const sign = rounded < 0 ? "-" : "";
    return sign + groups + (frac ? (language === "en" ? "." : ",") + frac : "");
}

function plain(value, language, decimals) {
    return format(value, language, decimals).replace(language === "en" ? /,/g : /\./g, "");
}
