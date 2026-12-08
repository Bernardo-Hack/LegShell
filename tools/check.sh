#!/usr/bin/env bash
# Static checks for the repo, without touching the running shell:
#   - shell scripts parse (bash -n; shellcheck when installed)
#   - Lua files parse (luac -p); the Hyprland config passes Hyprland's own check
#   - JSON files are valid
#   - every QML file imports the modules of the types and singletons it uses
#     (a missing `import qs.services` only shows up at runtime, as an
#     undefined name in one panel)
#   - every literal I18n.t("...") text has an English entry (warning only)
#   - the launcher's Shortcuts parser understands legshell/shell.lua and the
#     user/binds.lua model
#
# Usage: tools/check.sh [--qmllint]     (--qmllint also runs qmllint: noisy)
# Exit status: 0 = no errors (warnings allowed), 1 = errors.

set -uo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO" || exit 1

errors=0
warnings=0
if [ -t 1 ]; then R=$'\e[31m' Y=$'\e[33m' G=$'\e[32m' B=$'\e[1m' N=$'\e[0m'; else R= Y= G= B= N=; fi
step() { printf '%s==> %s%s\n' "$B" "$1" "$N"; }
ok()   { printf '  %sok%s %s\n' "$G" "$N" "$1"; }
err()  { printf '  %sERROR%s %s\n' "$R" "$N" "$1"; errors=$((errors + 1)); }
warn() { printf '  %swarn%s %s\n' "$Y" "$N" "$1"; warnings=$((warnings + 1)); }
skip() { printf '  -- %s\n' "$1"; }

QMLLINT=0
for a in "$@"; do
    case "$a" in
        --qmllint) QMLLINT=1 ;;
        -h|--help) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option: $a" >&2; exit 2 ;;
    esac
done

# ===== Shell scripts =====
step "Shell scripts"
mapfile -t scripts < <(git ls-files '*.sh'; git ls-files --others --exclude-standard '*.sh')
bad=0
for f in "${scripts[@]}"; do
    out="$(bash -n "$f" 2>&1)" || { err "$f: $out"; bad=1; }
done
[ "$bad" = 0 ] && ok "${#scripts[@]} scripts parse"
if command -v shellcheck >/dev/null; then
    if out="$(shellcheck -S warning "${scripts[@]}" 2>&1)"; then ok "shellcheck: clean"
    else printf '%s\n' "$out" | sed 's/^/    /'; warn "shellcheck found issues (above)"; fi
else
    skip "shellcheck not installed"
fi

# ===== Lua / Hyprland =====
step "Lua and the Hyprland config"
if command -v luac >/dev/null; then
    mapfile -t luas < <(git ls-files '*.lua'; git ls-files --others --exclude-standard '*.lua')
    bad=0
    for f in "${luas[@]}"; do
        out="$(luac -p "$f" 2>&1)" || { err "$out"; bad=1; }
    done
    [ "$bad" = 0 ] && ok "${#luas[@]} Lua files parse"
else
    skip "luac not installed"
fi
if command -v Hyprland >/dev/null; then
    # Must sit next to hyprland.lua so its require()s find legshell/ and user/
    # (here: the repo's defaults and the user/ templates).
    check="hypr/.check-verify.lua"
    cat hypr/hyprland.lua > "$check"
    out="$(Hyprland --verify-config -c "$check" 2>&1 </dev/null)"
    rm -f "$check"
    if grep -q "config ok" <<<"$out"; then
        ok "Hyprland --verify-config: config ok"
    else
        printf '%s\n' "$out" | grep -v DEBUG | grep -v '^\s*$' | tail -n 15 | sed 's/^/    /'
        err "Hyprland --verify-config failed (above)"
    fi
else
    skip "Hyprland not installed"
fi

# ===== JSON =====
step "JSON"
mapfile -t jsons < <(git ls-files '*.json'; git ls-files --others --exclude-standard '*.json')
bad=0
for f in "${jsons[@]}"; do
    out="$(python3 -I -c 'import json,sys; json.load(open(sys.argv[1], encoding="utf-8"))' "$f" 2>&1)" \
        || { err "$f: ${out##*$'\n'}"; bad=1; }
done
[ "$bad" = 0 ] && ok "${#jsons[@]} JSON files are valid"

# ===== QML imports and translations =====
step "QML imports and translations"
out="$(python3 -I - "$REPO/shell" <<'PY'
import os, re, sys

root = sys.argv[1]
# Names that also exist outside the shell (JavaScript's Date, QtQuick.Controls'
# Slider): their bare use doesn't prove the shell's type is meant.
AMBIGUOUS = {"Date", "Slider"}

files = []
for d, _, names in os.walk(root):
    for n in names:
        if n.endswith(".qml"):
            files.append(os.path.join(d, n))

def module_of(path):
    rel = os.path.relpath(os.path.dirname(path), root)
    return "qs" if rel == "." else "qs." + rel.replace(os.sep, ".")

defined = {}            # type name -> set of modules
for f in files:
    name = os.path.basename(f)[:-4]
    if name[0].isupper():
        defined.setdefault(name, set()).add(module_of(f))

STRIP = re.compile(r'//[^\n]*|/\*.*?\*/|"(?:[^"\\\n]|\\.)*"|\'(?:[^\'\\\n]|\\.)*\'|`(?:[^`\\]|\\.)*`', re.S)
WORD = re.compile(r'(?<![\w.$])([A-Z]\w*)\b')

problems = 0
for f in sorted(files):
    src = open(f, encoding="utf-8").read()
    imports = set(re.findall(r'^\s*import\s+(qs(?:\.\w+)*)\s*$', src, re.M))
    mod = module_of(f)
    code = STRIP.sub(" ", "\n".join(l for l in src.split("\n") if not re.match(r'\s*(import|pragma|\.pragma|\.import)\b', l)))
    missing = {}
    for m in WORD.finditer(code):
        name = m.group(1)
        if name not in defined or name in AMBIGUOUS:
            continue
        mods = defined[name]
        if mod in mods or mods & imports:
            continue
        missing.setdefault(name, sorted(mods))
    for name, mods in sorted(missing.items()):
        print(f"ERR {os.path.relpath(f, root)}: uses {name} without `import {' or '.join(mods)}`")
        problems += 1

# Translations: literal I18n.t("...") keys missing from the English dictionary
i18n = open(os.path.join(root, "config", "I18n.qml"), encoding="utf-8").read()
en_part = i18n[i18n.find("property var en"):]
def unescape(s):
    return re.sub(r'\\(.)', r'\1', s)
en_keys = {unescape(k) for k in re.findall(r'"((?:[^"\\]|\\.)*)"\s*:', en_part)}
missing_t = {}
for f in files + [os.path.join(d, n) for d, _, ns in os.walk(root) for n in ns if n.endswith(".js")]:
    if os.path.basename(f) == "I18n.qml":
        continue                      # its comments show I18n.t() examples
    src = open(f, encoding="utf-8").read()
    for k in re.findall(r'I18n\.t\(\s*"((?:[^"\\]|\\.)*)"', src):
        k = unescape(k)
        if k not in en_keys:
            missing_t.setdefault(k, os.path.relpath(f, root))
for k, f in sorted(missing_t.items(), key=lambda kv: kv[1]):
    print(f"WARN {f}: no English text for {k!r}")
print(f"OK {len(files)} QML files, {len(en_keys)} English texts")
PY
)"
qml_err=0
while IFS= read -r line; do
    case "$line" in
        ERR\ *)  err "${line#ERR }"; qml_err=1 ;;
        WARN\ *) warn "${line#WARN }" ;;
        OK\ *)   [ "$qml_err" = 0 ] && ok "imports: ${line#OK }" ;;
        *) [ -n "$line" ] && err "$line" ;;
    esac
done <<<"$out"

if [ "$QMLLINT" = 1 ]; then
    lint="$(command -v qmllint || echo /usr/lib/qt6/bin/qmllint)"
    if [ -x "$lint" ]; then
        find shell -name '*.qml' -print0 | xargs -0 "$lint" 2>&1 | sed 's/^/    /' | tail -n 80
        skip "qmllint output above (informational: it doesn't know Quickshell's types)"
    else
        skip "qmllint not installed"
    fi
fi

# ===== Shortcuts parser =====
step "Shortcuts tab (launcher/Binds.js)"
if command -v node >/dev/null; then
    out="$(node - "$REPO" <<'JS' 2>&1
const fs = require("fs"), path = require("path");
const repo = process.argv[2];
const src = fs.readFileSync(path.join(repo, "shell/launcher/Binds.js"), "utf8").replace(/^\.pragma library\s*$/m, "");
const Binds = new Function(src + "\nreturn { parse };")();
const read = f => { try { return fs.readFileSync(path.join(repo, "hypr", f), "utf8"); } catch { return ""; } };
const binds = Binds.parse([read("legshell/shell.lua"), read("user/binds.lua")].join("\n"), read("user/variables.lua"));
const bad = binds.filter(b => !b.keys || !b.action || /undefined|\[object/.test(JSON.stringify(b)));
for (const b of bad) console.log("ERR bind not understood: " + JSON.stringify(b));
console.log(`OK ${binds.length} binds, ${new Set(binds.map(b => b.group)).size} groups`);
JS
)"
    while IFS= read -r line; do
        case "$line" in
            ERR\ *) err "${line#ERR }" ;;
            OK\ *)  ok "${line#OK }" ;;
            *) [ -n "$line" ] && err "$line" ;;
        esac
    done <<<"$out"
else
    skip "node not installed"
fi

echo
if [ "$errors" -gt 0 ]; then
    printf '%s%d error(s)%s, %d warning(s)\n' "$R" "$errors" "$N" "$warnings"
    exit 1
fi
printf '%sno errors%s, %d warning(s)\n' "$G" "$N" "$warnings"
