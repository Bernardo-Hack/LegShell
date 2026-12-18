#!/usr/bin/env bash
# Coming from Noctalia (docs/install.md §4.10, done for you). Run it after
# install.sh, with LegShell already working, in two steps:
#
#   tools/migrate-noctalia.sh [--dry-run] [--yes]
#     1. turns Noctalia off: in ~/.config/hypr, comments out what still starts
#        or calls it (its autostart line, its keys, its window/layer rules),
#        stops it, and restarts LegShell
#     2. the other apps' colors: noctalia.* → quickshell.* (GTK, kitty,
#        alacritty, btop, qt6ct, Dolphin)
#     Each file it changes is backed up first; undo: the undo.sh it writes.
#
#   tools/migrate-noctalia.sh --remove [--dry-run] [--yes]
#     after logging in through LegShell's login screen once (when greetd is
#     the login screen):
#     3. checks that nothing goes missing with the packages (the login
#        screen, the NVIDIA variables)
#     4. marks what's still in use as explicitly installed, then removes
#        noctalia, cachyos-hypr-noctalia and noctalia-greeter (pacman shows
#        the list and asks)
#     5. Noctalia's leftover settings, state and themes: kept in a .tar.gz,
#        then deleted
#
#   --dry-run   show what it would do, change nothing
#   --yes       don't ask: take the default answer everywhere
set -euo pipefail

REPO="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
HYPR="$CONFIG/hypr"
TS="$(date +%Y%m%d-%H%M%S)"
MIG="$STATE_HOME/legshell/noctalia-$TS"
TAG="(Noctalia: commented out by tools/migrate-noctalia.sh)"

DRY=0 YES=0 REMOVE=0
for arg in "$@"; do
    case "$arg" in
        --dry-run) DRY=1 ;;
        --yes) YES=1 ;;
        --remove) REMOVE=1 ;;
        -h|--help) sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
        *) printf 'unknown option: %s (see --help)\n' "$arg" >&2; exit 1 ;;
    esac
done

if [ -t 1 ]; then B=$'\e[1m' G=$'\e[32m' Y=$'\e[33m' R=$'\e[31m' D=$'\e[2m' N=$'\e[0m'; else B="" G="" Y="" R="" D="" N=""; fi
step() { printf '\n%s==> %s%s\n' "$B" "$*" "$N"; }
ok()   { printf '  %s✓%s %s\n' "$G" "$N" "$*"; }
info() { printf '  %s\n' "$*"; }
warn() { printf '  %s!%s %s\n' "$Y" "$N" "$*"; }
die()  { printf '%serror:%s %s\n' "$R" "$N" "$*" >&2; exit 1; }
run()  { if [ "$DRY" = 1 ]; then printf '  %swould run:%s %s\n' "$D" "$N" "$*"; else "$@"; fi; }
short() { printf '%s' "${1/#$HOME/\~}"; }
# ask "Question?" y|n → 0 for yes. --yes (or no terminal) takes the default.
ask() {
    local def="$2" reply
    if [ "$YES" = 1 ] || [ ! -t 0 ]; then [ "$def" = y ]; return; fi
    read -r -p "  $1 [$([ "$def" = y ] && echo Y/n || echo y/N)] " reply || reply=""
    reply="${reply:-$def}"
    [[ "$reply" =~ ^[YySs] ]]
}
installed() { pacman -Qq "$@" 2>/dev/null || true; }

# A copy of a file under $MIG/files (same path from $HOME), before changing it.
# undo.sh copies them all back.
backup() {
    local rel="${1#"$HOME"/}"
    [ "$DRY" = 1 ] && return 0
    [ -e "$MIG/files/$rel" ] && return 0
    mkdir -p "$(dirname "$MIG/files/$rel")"
    cp -a "$1" "$MIG/files/$rel"
    if [ ! -f "$MIG/undo.sh" ]; then
        cat > "$MIG/undo.sh" <<EOF
#!/usr/bin/env bash
# Undoes tools/migrate-noctalia.sh of $TS: puts back the files it changed
# (the package removal and the deleted leftovers are not undone here: the
# leftovers are in noctalia-files.tar.gz, next to this script)
set -eu
cp -a "$MIG/files/." "$HOME/"
[ -z "\${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || hyprctl reload >/dev/null
echo "files put back; start Noctalia again with: noctalia &"
EOF
        chmod +x "$MIG/undo.sh"
    fi
}

# ===== Checks =====

[ "$(id -u)" != 0 ] || die "run it as your user (it asks for sudo when it needs it)"
[ -f "$REPO/shell/shell.qml" ] || die "LegShell not found in $REPO"
[ -e "$CONFIG/quickshell/legshell" ] || die "LegShell isn't installed yet: run $(short "$REPO")/install.sh first"

noctalia_pkgs="$(installed noctalia cachyos-hypr-noctalia noctalia-greeter | xargs)"
noctalia_files=(
    "$CONFIG/noctalia" "$STATE_HOME/noctalia" "$CACHE_HOME/noctalia"
    "$CONFIG/gtk-3.0/noctalia.css" "$CONFIG/gtk-4.0/noctalia.css"
    "$CONFIG/qt5ct/colors/noctalia.conf" "$CONFIG/qt6ct/colors/noctalia.conf"
    "$DATA_HOME/color-schemes/noctalia.colors"
    "$CONFIG/kitty/themes/noctalia.conf" "$CONFIG/alacritty/themes/noctalia.toml"
    "$CONFIG/btop/themes/noctalia.theme"
)
# The apps' configs that point at the color files
color_configs=("$CONFIG/gtk-3.0/gtk.css" "$CONFIG/gtk-4.0/gtk.css" "$CONFIG/kitty/kitty.conf"
               "$CONFIG/alacritty/alacritty.toml" "$CONFIG/btop/btop.conf" "$CONFIG/qt6ct/qt6ct.conf"
               "$CONFIG/dolphinrc")
left=(); for f in "${noctalia_files[@]}" "$CONFIG"/gtk-[34].0/noctalia*.css; do [ -e "$f" ] && left+=("$f"); done
mapfile -t left < <(printf '%s\n' "${left[@]}" | sort -u | sed '/^$/d')

if [ -z "$noctalia_pkgs" ] && [ "${#left[@]}" = 0 ] && ! command -v noctalia >/dev/null \
    && ! grep -rqis noctalia --include='*.lua' "$HYPR" 2>/dev/null; then
    ok "no Noctalia here (packages, files or Hyprland lines): nothing to do"
    exit 0
fi

printf '%sComing from Noctalia%s%s\n' "$B" "$([ "$REMOVE" = 1 ] && echo ": removing it" || echo ": turning it off")" "$N"
[ "$DRY" = 1 ] && warn "dry run: nothing will change"

# ===== Hyprland: what still calls Noctalia =====

# Comments out, in one Lua file, the statements that mention Noctalia (in
# code, not in comments): a line that is whole by itself (its brackets close
# on it: an exec line, a bind, a table entry), or a whole hl.*_rule({...}) at
# the top level (a window or layer rule). A line in the middle of anything
# else (of a multi-line call inside hl.on(...)) is only reported:
# "MANUAL<TAB>line<TAB>text" on stderr.
# The new file on stdout; "DONE<TAB>line<TAB>text" on stderr per line commented.
comment_noctalia() {
    awk -v tag="$TAG" '
        # The line without strings and comments, for the bracket count
        function code(s) {
            gsub(/"([^"\\]|\\.)*"/, "\"\"", s); gsub(/'\''([^'\''\\]|\\.)*'\''/, "\"\"", s)
            sub(/--.*/, "", s); return s
        }
        # Same, keeping the strings (the name is often only in one)
        function nocomment(s) { sub(/[[:space:]]*--[^"'\'']*$/, "", s); return (s ~ /^[[:space:]]*--/) ? "" : s }
        function depth(s,   c, o, x) {
            c = code(s); x = c
            o = gsub(/[({]/, "", x); x = c
            return o - gsub(/[)}]/, "", x)
        }
        function mentions(s) { return tolower(nocomment(s)) ~ /noctalia/ }
        function out(s, done,   ind) {
            if (!done) { print s; return }
            ind = s; sub(/[^[:space:]].*/, "", ind)
            print ind "-- " substr(s, length(ind) + 1)
        }
        function flush(   i, hit, fn, own, rule) {
            if (n == 0) return
            hit = 0; fn = 0
            for (i = 1; i <= n; i++) { if (mentions(buf[i])) hit = 1; if (code(buf[i]) ~ /(^|[^[:alnum:]_])function([^[:alnum:]_]|$)/) fn = 1 }
            # (a whole multi-line table of binds would take the others along: only rules)
            rule = buf[1] ~ /^[[:space:]]*(local[[:space:]]+[[:alnum:]_]+[[:space:]]*=[[:space:]]*)?hl\.[a-z_]*rule[[:space:]]*\(/
            if (hit && (n == 1 || (rule && !fn))) {
                ind = buf[1]; sub(/[^[:space:]].*/, "", ind); print ind "-- " tag
                for (i = 1; i <= n; i++) { out(buf[i], 1); printf "DONE\t%d\t%s\n", start + i - 1, buf[i] > "/dev/stderr" }
            } else {
                for (i = 1; i <= n; i++) {
                    own = mentions(buf[i]) && depth(buf[i]) == 0 && code(buf[i]) !~ /(^|[^[:alnum:]_])(function|end)([^[:alnum:]_]|$)/
                    if (own) { ind = buf[i]; sub(/[^[:space:]].*/, "", ind); print ind "-- " tag; out(buf[i], 1)
                               printf "DONE\t%d\t%s\n", start + i - 1, buf[i] > "/dev/stderr" }
                    else { out(buf[i], 0); if (mentions(buf[i])) printf "MANUAL\t%d\t%s\n", start + i - 1, buf[i] > "/dev/stderr" }
                }
            }
            n = 0
        }
        {
            if (n == 0) start = NR
            buf[++n] = $0; d += depth($0)
            if (d <= 0) { d = 0; flush() }
        }
        END { flush() }
    ' "$1"
}

if [ "$REMOVE" = 0 ]; then
    [ -z "$noctalia_pkgs" ] || [ "$(systemctl --user is-active legshell 2>/dev/null)" = active ] \
        || warn "LegShell isn't running (systemctl --user status legshell): with Noctalia off you'd have no bar"

    step "Hyprland: what still starts or calls Noctalia"
    manual=() changed=0
    while IFS= read -r -d '' f; do
        grep -qi noctalia "$f" || continue
        tmp="$(mktemp)" log="$(mktemp)"
        comment_noctalia "$f" > "$tmp" 2> "$log"
        if grep -q '^DONE' "$log"; then
            info "$(short "$f"):"
            while IFS=$'\t' read -r _ line text; do info "  ${D}$line:$N $(printf '%s' "$text" | sed 's/^[[:space:]]*//')"; done < <(grep '^DONE' "$log")
            if [ "$DRY" = 0 ]; then backup "$f"; cat "$tmp" > "$f"; fi
            changed=$((changed + 1))
        fi
        while IFS=$'\t' read -r _ line text; do manual+=("$(short "$f"):$line: $(printf '%s' "$text" | sed 's/^[[:space:]]*//')"); done < <(grep '^MANUAL' "$log" || true)
        rm -f "$tmp" "$log"
    done < <(find "$HYPR" -name '*.lua' -type f -not -path "$HYPR/legshell/*" -print0 2>/dev/null)
    if [ "$changed" -gt 0 ]; then
        ok "commented out in $changed file(s) $([ "$DRY" = 1 ] && echo "(would be)")"
        info "${D}keys that called Noctalia (noctalia msg ...): LegShell's are in hypr/legshell/shell.lua;"
        info "for your own, the equivalent commands are in docs/ipc.md$N"
    else
        ok "nothing left in ~/.config/hypr"
    fi
    if [ "${#manual[@]}" -gt 0 ]; then
        warn "these lines mention Noctalia inside a larger statement: change them by hand"
        for m in "${manual[@]}"; do info "  $m"; done
    fi

    # Started some other way: a user service or XDG autostart
    if systemctl --user is-enabled noctalia.service >/dev/null 2>&1; then
        run systemctl --user disable noctalia.service
        ok "noctalia.service disabled"
    fi
    for f in "$CONFIG"/autostart/*noctalia*.desktop; do
        [ -e "$f" ] || continue
        if [ "$DRY" = 0 ]; then backup "$f"; rm -f "$f"; fi
        ok "$(short "$f") removed $([ "$DRY" = 1 ] && echo "(would be)")"
    done

    step "Stopping Noctalia"
    if pgrep -x noctalia >/dev/null || pgrep -f 'qs .*noctalia|quickshell .*noctalia' >/dev/null; then
        if ask "Close Noctalia now and restart LegShell?" y; then
            run pkill -x noctalia || true
            run pkill -f 'qs .*noctalia|quickshell .*noctalia' || true
            run systemctl --user restart legshell
            ok "Noctalia closed, LegShell restarted"
        else
            info "left running: it won't start again at the next login"
        fi
    else
        ok "not running"
    fi
    if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        if [ "$DRY" = 1 ]; then run hyprctl reload; else hyprctl reload >/dev/null; fi
    fi

    # ===== The other apps' colors =====

    step "The other apps' colors: noctalia → quickshell"
    colors_changed=0
    for f in "${color_configs[@]}"; do
        [ -f "$f" ] && grep -qi noctalia "$f" || continue
        new="$(sed -E 's/noctalia(\.(css|conf|toml|theme|colors))/quickshell\1/g
                       s/^([[:space:]]*color_theme[[:space:]]*=[[:space:]]*")noctalia(")/\1quickshell\2/
                       s/^ColorScheme=noctalia$/ColorScheme=quickshell/' "$f")"
        if [ "$new" = "$(cat "$f")" ]; then
            warn "$(short "$f") mentions Noctalia in a way this script doesn't know: change it by hand"
            continue
        fi
        if [ "$DRY" = 0 ]; then backup "$f"; printf '%s\n' "$new" > "$f"; fi
        ok "$(short "$f") $([ "$DRY" = 1 ] && echo "(would be)")"
        colors_changed=1
    done
    [ "$colors_changed" = 1 ] || ok "no app config pointing at Noctalia's colors"
    [ ! -f "$CONFIG/qt5ct/qt5ct.conf" ] || ! grep -qi noctalia "$CONFIG/qt5ct/qt5ct.conf" \
        || warn "qt5ct uses Noctalia's colors: LegShell only writes qt6ct's (Qt 5 apps keep the old file until step 5 deletes it)"
    info "${D}the files they point to are written by LegShell (Settings → Applications → App themes)$N"

    step "Noctalia turned off"
    [ "$DRY" = 1 ] && { warn "dry run: nothing was changed"; exit 0; }
    [ ! -f "$MIG/undo.sh" ] || info "undo: bash $(short "$MIG")/undo.sh"
    if [ -n "$noctalia_pkgs" ] || [ "${#left[@]}" -gt 0 ]; then
        info "next, once everything works (and after logging in through LegShell's login screen,"
        info "if you set it up): $(short "$REPO")/tools/migrate-noctalia.sh --remove"
    fi
    exit 0
fi

# ===== --remove: 3. nothing goes missing =====

step "Before removing"
[ "$(systemctl --user is-active legshell 2>/dev/null)" = active ] \
    || die "LegShell isn't running (systemctl --user status legshell): fix that before removing Noctalia"
# Step 1 done: nothing still starting Noctalia or pointing at its colors
# (the files deleted in step 5)
! grep -rhis --include='*.lua' -e 'exec_cmd("noctalia' -e 'noctalia msg' "$HYPR" 2>/dev/null | grep -vq '^[[:space:]]*--' \
    || die "~/.config/hypr still starts or calls Noctalia: run this script without --remove first"
for f in "${color_configs[@]}"; do
    ! grep -qis noctalia "$f" || die "$(short "$f") still uses Noctalia's colors: run this script without --remove first"
done

# The login screen: greetd's command must not be noctalia-greeter's
greetd_conf=/etc/greetd/config.toml
if [ -r "$greetd_conf" ] && systemctl is-enabled greetd >/dev/null 2>&1; then
    cmd="$(sed -n '/^\[default_session\]/,/^\[/ s/^[[:space:]]*command[[:space:]]*=[[:space:]]*//p' "$greetd_conf" | head -n1)"
    if printf '%s' "$cmd" | grep -q qs-greeter; then
        ask "Have you logged in through LegShell's login screen since setting it up?" n \
            || die "reboot and log in through it first: until then, noctalia-greeter is the way back (already did? run this without --yes and answer y)"
        ok "login screen: LegShell's"
    elif printf '%s' "$cmd" | grep -qi noctalia; then
        die "greetd still opens Noctalia's login screen: set up LegShell's (sudo $(short "$REPO")/greeter/install.sh, reboot, log in through it), then run this again"
    else
        ok "login screen: ${cmd:-not set}"
    fi
fi

# NVIDIA-only PCs: the variables cachyos-hypr-noctalia set (in /etc/profile.d/Hyprland.sh, which goes with it)
if [ -d /sys/module/nvidia ] && [ ! -d /sys/module/i915 ] && [ ! -d /sys/module/amdgpu ]; then
    grep -qs GBM_BACKEND=nvidia-drm "$CONFIG/uwsm/env" \
        || die "only an NVIDIA GPU here, and ~/.config/uwsm/env doesn't set GBM_BACKEND/EGL_PLATFORM (Noctalia's package did): run $(short "$REPO")/install.sh again (it adds them), then this"
    ok "NVIDIA: the variables are in ~/.config/uwsm/env"
fi

# ===== 4. Packages =====

step "Packages"
if [ -z "$noctalia_pkgs" ]; then
    ok "Noctalia's packages aren't installed"
else
    # What cachyos-hypr-noctalia pulled in as dependencies and is still in use
    # (the login screen, the session, the portal, brightness, screenshots...)
    keep=(greetd greetd-agreety uwsm xdg-desktop-portal-hyprland swash grim slurp ddcutil brightnessctl
          qt6ct wl-clipboard xorg-xhost gnome-keyring adw-gtk-theme nwg-look kde-cli-tools hyprpicker
          gnome-calculator gnome-text-editor qview cachyos-alacritty-config)
    mapfile -t asdeps < <(comm -12 <(installed "${keep[@]}" | sort) <(pacman -Qqd 2>/dev/null | sort))
    if [ "${#asdeps[@]}" -gt 0 ]; then
        info "kept (installed as Noctalia's dependencies, still used): ${asdeps[*]}"
        run sudo pacman -D --asexplicit "${asdeps[@]}"
    fi
    info "pacman lists what goes before asking: Noctalia's packages, plus libraries only they used"
    info "${D}(usually wlroots0.20 and libliftoff, from the old login screen)$N"
    # shellcheck disable=SC2086 # (a list of package names)
    if run sudo pacman -Rns $noctalia_pkgs; then
        ok "removed: $noctalia_pkgs $([ "$DRY" = 1 ] && echo "(would be)")"
    else
        warn "pacman didn't remove them (answered no, or something depends on them): the rest goes on"
    fi
fi

# ===== 5. Leftover files =====

step "Noctalia's leftover files"
if [ "${#left[@]}" = 0 ]; then
    ok "none"
else
    for f in "${left[@]}"; do info "$(short "$f")"; done
    if ask "Delete them? (a .tar.gz copy is kept first)" y; then
        rel=(); for f in "${left[@]}"; do rel+=("${f#"$HOME"/}"); done
        run mkdir -p "$MIG"
        run tar -czf "$MIG/noctalia-files.tar.gz" -C "$HOME" "${rel[@]}"
        run rm -rf "${left[@]}"
        ok "deleted (copy: $(short "$MIG")/noctalia-files.tar.gz)"
    fi
fi

step "Noctalia removed"
[ "$DRY" = 1 ] && warn "dry run: nothing was changed"
exit 0
