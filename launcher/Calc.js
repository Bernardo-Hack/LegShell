.pragma library

// The launcher's calculator (launcher/providers/CalcProvider.qml): a small
// parser for typed math — no eval(), only numbers and math.
//
//   12*7+3   2^10   (1+2)/3   1,5 + 2   7 x 8   10 ÷ 4
//   15% de 80 / 15% of 80   → 12        100 + 10%   → 110 (adds 10% of 100)
//   20%      → 0,2           sqrt(2)  raiz(9)  sin cos tan log ln abs round
//   pi  π  e
//
// evaluate(text) → a number, or null when it isn't math (or isn't done yet).

const FUNCTIONS = {
    sqrt: Math.sqrt, raiz: Math.sqrt, abs: Math.abs, round: Math.round, arred: Math.round,
    floor: Math.floor, ceil: Math.ceil, ln: Math.log, log: Math.log10,
    sin: Math.sin, sen: Math.sin, cos: Math.cos, tan: Math.tan, tg: Math.tan,
    asin: Math.asin, acos: Math.acos, atan: Math.atan, exp: Math.exp
};
const CONSTANTS = { pi: Math.PI, "π": Math.PI, e: Math.E };

// "1.234,5" → 1234.5 (pt) and "1,234.5" / "1234.5" → 1234.5 (en): a comma
// followed by exactly 3 digits and then a dot is a thousands separator; a lone
// comma is a decimal one.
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
            // Several separators: the last one is the decimal one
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
            else return null;   // a word that isn't math: not a calculation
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

// Recursive descent: expr = term (+|- term)*, term = unary (*|/|of unary)*,
// unary = -unary | power, power = postfix (^ unary)?, postfix = primary %*
// (so -3^2 = -(3^2) = -9, like on paper)
// Each returns { v: value, pct: true when it ended in "%" } so "100 + 10%"
// can mean "100 plus 10% of it".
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
            // "2(3+1)" / "2 sqrt 4" / "2pi": implicit multiplication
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
            // "100 + 10%" = 100 + 10% of 100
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
    // A plain number isn't a calculation (it would show up for every number typed)
    const hasMath = tokens.some(t => t.t === "fn" || t.constant || (t.t === "op" && t.v !== "(" && t.v !== ")"));
    if (!hasMath) return null;
    try {
        const v = parse(tokens);
        return Number.isFinite(v) ? v : null;
    } catch (e) {
        return null;
    }
}

// 1234.5 → "1.234,5" (pt) / "1,234.5" (en), at most 10 decimals, no "0.30000000000000004"
function format(value, language) {
    const rounded = Math.round(value * 1e10) / 1e10;
    const [int, frac] = Math.abs(rounded).toString().includes("e")
        ? [Math.abs(rounded).toString(), ""]
        : Math.abs(rounded).toFixed(10).replace(/0+$/, "").replace(/\.$/, "").split(".");
    const groups = int.replace(/\B(?=(\d{3})+(?!\d))/g, language === "en" ? "," : ".");
    const sign = rounded < 0 ? "-" : "";
    return sign + groups + (frac ? (language === "en" ? "." : ",") + frac : "");
}

// What gets copied: no thousands separators ("1234,5" / "1234.5")
function plain(value, language) {
    return format(value, language).replace(language === "en" ? /,/g : /\./g, "");
}
