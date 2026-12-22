#!/usr/bin/env bash
# LegShell installer. Run it as your user (it asks for sudo only for packages
# and system services), from the clone or straight from GitHub: without a
# clone next to it, it clones LegShell into ~/.local/share/legshell itself
# (or $LEGSHELL_DIR) and runs the install.sh in there.
#
#   curl -fsSL https://raw.githubusercontent.com/Bernardo-Hack/quickshell/main/install.sh | bash
#   (options after it: ... | bash -s -- --integrate)
#   ~/.local/share/legshell/install.sh        (from a clone)
#
#   ./install.sh              full: LegShell's Hyprland config (yours is backed up;
#                             your other files in ~/.config/hypr stay)
#   ./install.sh --integrate  keep your Hyprland config (Lua): add only what the
#                             shell needs (its keys, blur) with one require line
#
#   --dry-run       show what it would do, change nothing
#   --yes           don't ask: take the default answer everywhere
#   --no-packages   skip installing packages
#   --greeter       also set up the login screen (greetd); without it, a
#                   first install asks
#   --no-start      enable the services but don't start them now
#
# Coming from Noctalia: at the end it offers to turn it off
# (tools/migrate-noctalia.sh; removing it is a second run of that, later).
#
# Safe to run again: what's already in place is skipped, your files in
# ~/.config/hypr/user are never overwritten. update.sh pulls and runs it again;
# uninstall.sh undoes it (from the record in ~/.local/state/legshell/install.env).
set -euo pipefail

# The folder this script is in ("" when it's read from a pipe)
SELF="${BASH_SOURCE[0]:-}"
REPO=""
[ -f "$SELF" ] && REPO="$(cd "$(dirname "$(readlink -f "$SELF")")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
HYPR="$CONFIG/hypr"
QS_LINK="$CONFIG/quickshell/legshell"
UNITS="$CONFIG/systemd/user"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/legshell"
RECORD="$STATE/install.env"
TS="$(date +%Y%m%d-%H%M%S)"
GREETER_DIR="${LEGSHELL_GREETER_DIR:-/var/lib/qs-greeter}"   # (tests point it elsewhere)
BLOCK_BEGIN="-- >>> LegShell (install.sh --integrate; uninstall.sh removes this block)"
BLOCK_END="-- <<< LegShell"

MODE="" DRY=0 YES=0 PACKAGES=1 GREETER=0 START=1 UPDATE=0
for arg in "$@"; do
    case "$arg" in
        --full) MODE=full ;;
        --integrate) MODE=integrate ;;
        --dry-run) DRY=1 ;;
        --yes|-y) YES=1 ;;
        --no-packages) PACKAGES=0 ;;
        --greeter) GREETER=1 ;;
        --no-start) START=0 ;;
        --update) UPDATE=1 ;;   # (update.sh) the mode from the record, restart the shell at the end
        -h|--help) sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option: $arg (see --help)" >&2; exit 1 ;;
    esac
done

# ===== Output and helpers =====

if [ -t 1 ]; then B=$'\e[1m' G=$'\e[32m' Y=$'\e[33m' R=$'\e[31m' D=$'\e[2m' N=$'\e[0m'; else B="" G="" Y="" R="" D="" N=""; fi
step() { printf '\n%s==> %s%s\n' "$B" "$*" "$N"; }
ok()   { printf '  %s✓%s %s\n' "$G" "$N" "$*"; }
info() { printf '  %s\n' "$*"; }
warn() { printf '  %s!%s %s\n' "$Y" "$N" "$*"; }
die()  { printf '%serror:%s %s\n' "$R" "$N" "$*" >&2; exit 1; }

# Runs a command, or only shows it with --dry-run
run() {
    if [ "$DRY" = 1 ]; then printf '  %swould run:%s %s\n' "$D" "$N" "$*"; else "$@"; fi
}

# ask "Question?" y|n → 0 for yes. --yes (or no terminal) takes the default.
ask() {
    local def="$2" reply
    if [ "$YES" = 1 ] || [ ! -t 0 ]; then [ "$def" = y ]; return; fi
    read -r -p "  $1 [$([ "$def" = y ] && echo Y/n || echo y/N)] " reply || reply=""
    reply="${reply:-$def}"
    [[ "$reply" =~ ^[YySs] ]]
}

# ===== 0. Getting LegShell (no clone next to this script) =====

# Piped from GitHub (or a lone copy of install.sh) there's no LegShell folder
# here: clone it into $LEGSHELL_DIR (~/.local/share/legshell) and run the
# install.sh in it with the same options. A function, so a download cut
# halfway runs nothing.
LEGSHELL_GIT="${LEGSHELL_GIT:-https://github.com/Bernardo-Hack/quickshell.git}"
bootstrap() {
    local dest="${LEGSHELL_DIR:-$HOME/.local/share/legshell}" tmp=0
    [ "$(id -u)" != 0 ] || die "run it as your user, not root (it asks for sudo when needed)"
    command -v pacman >/dev/null || die "LegShell's installer is for Arch and derivatives (pacman)"
    step "Getting LegShell"

    if [ -f "$dest/shell/shell.qml" ] && [ -f "$dest/install.sh" ]; then
        ok "already in ${dest/#$HOME/\~}"
        if [ "$DRY" = 0 ] && git -C "$dest" rev-parse --git-dir >/dev/null 2>&1; then
            if git -C "$dest" pull --ff-only --quiet; then ok "up to date"
            else warn "couldn't update it (git pull): installing what's there"; fi
        fi
    elif [ -e "$dest" ] && [ -n "$(ls -A "$dest" 2>/dev/null)" ]; then
        die "${dest/#$HOME/\~} exists and isn't LegShell: move it, or pick another folder with LEGSHELL_DIR=..."
    else
        if ! command -v git >/dev/null; then
            info "git isn't installed"
            [ "$DRY" = 0 ] || die "dry run: install git to see the rest"
            if ask "Install it with pacman?" y; then sudo pacman -S --needed git; else die "LegShell needs git"; fi
        fi
        # Dry run: into a temporary folder, deleted after
        if [ "$DRY" = 1 ]; then dest="$(mktemp -d)" tmp=1; info "dry run: cloning into $dest (deleted after)"; fi
        if ! git clone --quiet "$LEGSHELL_GIT" "$dest"; then
            [ "$tmp" = 0 ] || rm -rf "$dest"
            die "couldn't clone $LEGSHELL_GIT"
        fi
        ok "cloned into ${dest/#$HOME/\~}"
    fi

    # Read from a pipe, this script's stdin is the download: the questions go
    # to the terminal instead (without one, --yes's defaults, as before)
    local input=/dev/stdin
    if [ ! -t 0 ] && { : </dev/tty; } 2>/dev/null; then input=/dev/tty; fi
    if [ "$tmp" = 1 ]; then
        local rc=0
        bash "$dest/install.sh" "$@" <"$input" || rc=$?
        rm -rf "$dest"
        exit "$rc"
    fi
    exec bash "$dest/install.sh" "$@" <"$input"
}
[ -n "$REPO" ] && [ -f "$REPO/shell/shell.qml" ] || bootstrap "$@"

# The record: KEY='value' lines, kept across runs (the first backup is the one
# that matters to uninstall.sh)
declare -A REC=()
if [ -f "$RECORD" ]; then
    while IFS='=' read -r k v; do
        [[ "$k" =~ ^[A-Z_]+$ ]] || continue
        v="${v#\'}"; REC[$k]="${v%\'}"
    done < "$RECORD"
fi
remember() { [ -n "${REC[$1]:-}" ] && [ "${3:-}" != force ] || REC[$1]="$2"; }
save_record() {
    [ "$DRY" = 1 ] && return
    mkdir -p "$STATE"
    {
        echo "# LegShell install record (install.sh writes it, uninstall.sh reads it)"
        for k in $(printf '%s\n' "${!REC[@]}" | sort); do printf "%s='%s'\n" "$k" "${REC[$k]}"; done
    } > "$RECORD"
}

in_session() { [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null; }
is_link_to() { [ -L "$1" ] && [ "$(readlink -f "$1")" = "$(readlink -f "$2")" ]; }

# Puts a link at $2 pointing to $1; something else already there is moved aside
link() {
    local target="$1" at="$2"
    if is_link_to "$at" "$target"; then ok "${at/#$HOME/\~} → already linked"; return; fi
    if [ -e "$at" ] || [ -L "$at" ]; then
        warn "${at/#$HOME/\~} exists: moved to ${at/#$HOME/\~}.bak-$TS"
        run mv "$at" "$at.bak-$TS"
    fi
    run mkdir -p "$(dirname "$at")"
    run ln -s "$target" "$at"
    ok "${at/#$HOME/\~} → ${target/#$HOME/\~}"
}

# Version a.b.c >= wanted
version_ge() { [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -n1)" = "$2" ]; }

# ===== Checks =====

[ "$(id -u)" != 0 ] || die "run it as your user, not root (it asks for sudo when needed)"
command -v pacman >/dev/null || die "LegShell's installer is for Arch and derivatives (pacman)"
[ -f "$REPO/shell/shell.qml" ] && [ -f "$REPO/hypr/hyprland.lua" ] || die "run it from the LegShell folder (shell/ and hypr/ not found in $REPO)"

if [ -n "${REC[MODE]:-}" ]; then
    [ -z "$MODE" ] || [ "$MODE" = "${REC[MODE]}" ] \
        || die "installed with --${REC[MODE]}: run uninstall.sh before switching to --$MODE"
    MODE="${REC[MODE]}"
elif [ "$UPDATE" = 1 ]; then
    MODE=full
fi

printf '%sLegShell%s %s(%s)%s\n' "$B" "$N" "$D" "$(git -C "$REPO" describe --always --tags 2>/dev/null || echo "no git")" "$N"
[ "$DRY" = 1 ] && warn "dry run: nothing will change"
case "$REPO" in "$HOME/.local/share/legshell") ;; *) info "${D}folder: $REPO (links will point here: keep it where it is)$N" ;; esac

# ===== 1. Packages =====

# Section of packages.txt → names
packages_in() {
    awk -v want="[$1]" '/^\[/{ on = ($1 == want); next } on { sub(/#.*/, ""); if ($1) print $1 }' "$REPO/packages.txt"
}

have_terminal() {
    local t
    for t in "${TERMINAL:-}" kitty alacritty foot ghostty wezterm konsole gnome-terminal xterm xdg-terminal-exec; do
        [ -n "$t" ] && command -v "$t" >/dev/null && return 0
    done
    return 1
}

# The login screen: asked on a first install (--greeter already says yes;
# once it's set up, update.sh keeps it up to date). Asked here so its
# packages go in with the others.
GREETER_ASKED=0
if [ "$GREETER" = 0 ] && [ "$UPDATE" = 0 ] && [ ! -d "$GREETER_DIR" ]; then
    step "Login screen"
    info "LegShell has its own login screen (greetd), in your theme and wallpaper: docs/usage.md, \"Login screen\""
    if ask "Install it? (it asks again before switching to it)" n; then GREETER=1 GREETER_ASKED=1; fi
fi

if [ "$PACKAGES" = 1 ]; then
    step "Packages"
    mapfile -t wanted < <(packages_in required)
    have_terminal || mapfile -t -O "${#wanted[@]}" wanted < <(packages_in terminal)
    [ "$GREETER" = 1 ] && mapfile -t -O "${#wanted[@]}" wanted < <(packages_in greeter)

    # pacman -T: the ones not installed (by name or by a package that provides them)
    mapfile -t missing < <(pacman -T "${wanted[@]}" 2>/dev/null || true)
    if [ "${#missing[@]}" = 0 ]; then
        ok "all ${#wanted[@]} installed"
    else
        repo=() foreign=()
        for p in "${missing[@]}"; do
            if pacman -Si "$p" >/dev/null 2>&1; then repo+=("$p"); else foreign+=("$p"); fi
        done
        if [ "${#repo[@]}" -gt 0 ]; then
            info "missing: ${repo[*]}"
            if ask "Install them with pacman?" y; then run sudo pacman -S --needed "${repo[@]}"; else warn "skipped: what they do won't work"; fi
        fi
        if [ "${#foreign[@]}" -gt 0 ]; then
            helper=""; for h in paru yay; do command -v "$h" >/dev/null && { helper="$h"; break; }; done
            info "not in your repos (AUR): ${foreign[*]}"
            if [ -n "$helper" ] && ask "Install them with $helper?" y; then
                run "$helper" -S --needed "${foreign[@]}"
            else
                warn "install them yourself (AUR): ${foreign[*]}"
            fi
        fi
    fi
fi

# Hyprland with the Lua config
if command -v Hyprland >/dev/null; then
    hv="$(Hyprland --version 2>/dev/null | awk 'NR == 1 { print $2 }')"
    version_ge "${hv:-0}" 0.57 || die "Hyprland $hv is too old: LegShell needs 0.57 or newer (Lua config)"
elif [ "$DRY" = 0 ]; then
    die "Hyprland isn't installed"
fi
command -v qs >/dev/null || [ "$DRY" = 1 ] || die "Quickshell (qs) isn't installed"

# ===== 2. The mode =====

if [ -z "$MODE" ]; then
    if { [ -e "$HYPR/hyprland.lua" ] || [ -e "$HYPR/hyprland.conf" ]; } && ! is_link_to "$HYPR/hyprland.lua" "$REPO/hypr/hyprland.lua"; then
        step "You already have a Hyprland config"
        info "full:      LegShell's config replaces it (backed up; your monitors and keyboard layout are carried over)"
        info "integrate: you keep yours, plus one line that adds the shell's keys and blur (needs hyprland.lua)"
        if ask "Use LegShell's full config? (no = integrate)" y; then MODE=full; else MODE=integrate; fi
        ok "mode: $MODE"
    else
        MODE=full
    fi
fi
remember MODE "$MODE"
remember REPO "$REPO" force

# ===== 3. The shell =====

step "Shell"
link "$REPO/shell" "$QS_LINK"
[ ! -f "$CONFIG/quickshell/shell.qml" ] || info "${D}(your other Quickshell config in ${CONFIG/#$HOME/\~}/quickshell keeps working: LegShell is \"qs -c legshell\")$N"

# ===== 4. Hyprland =====

# Your monitors as they are now (Hyprland running), as hl.monitor lines
current_monitors() {
    in_session || return 0
    hyprctl monitors all 2>/dev/null | awk '
        /^Monitor / { name = $2; next }
        name && /^\t[0-9]+x[0-9]+@/ {
            split($1, m, "@"); rate = sprintf("%.2f", m[2]); sub(/\.?0+$/, "", rate)
            mode = m[1] "@" rate; pos = $3; next
        }
        name && /^\tscale:/ { scale = $2 }
        name && /^\tdisabled: true/ { off[name] = 1 }
        name && /^$/ {
            if (!off[name]) printf "hl.monitor({ output = \"%s\", mode = \"%s\", position = \"%s\", scale = \"%s\" })\n", name, mode, pos, scale
            name = ""
        }
        END {
            if (name && !off[name]) printf "hl.monitor({ output = \"%s\", mode = \"%s\", position = \"%s\", scale = \"%s\" })\n", name, mode, pos, scale
        }'
}

# Older installs: the look, the window/workspace/app binds and the window rules
# used to be LegShell's (hypr/legshell/*.lua), with user/ only adding to them.
# Now they are yours, in user/. Your binds.lua and rules.lua get LegShell's
# part in front (it used to load first) and variables.lua gets its values for
# what you didn't set; user_files then copies the new files (animations,
# decorations, misc). Runs once: afterwards user/decorations.lua exists.
# The models as they were then (hypr/user/ has changed since), so the result
# still loads the same settings as before.
ADOPT_FROM=f0828fc
adopt_model() {
    git -C "$REPO" show "$ADOPT_FROM:hypr/user/$1.lua" 2>/dev/null || cat "$REPO/hypr/user/$1.lua"
}

adopt_defaults() {
    local u="$HYPR/user" bak f tmp
    [ -d "$u" ] && [ ! -e "$u/decorations.lua" ] || return 0
    [ -e "$u/binds.lua" ] || [ -e "$u/rules.lua" ] || [ -e "$u/variables.lua" ] || return 0
    bak="$STATE/user-before-$TS"
    info "your user/ files are from before LegShell's look, binds and rules moved there: adding them"
    run mkdir -p "$bak"
    for f in binds rules variables; do
        [ -e "$u/$f.lua" ] || continue            # missing: user_files copies the model
        run cp -a "$u/$f.lua" "$bak/$f.lua"
        if [ "$DRY" = 1 ]; then continue; fi
        tmp="$(mktemp)"
        if [ "$f" = variables ]; then
            { cat "$u/$f.lua"; printf '\n-- LegShell'"'"'s values for what is not set above (added by install.sh)\n'
              adopt_model "$f" | sed -n 's/^\([A-Z][A-Z0-9_]*\)[[:space:]]*=[[:space:]]*\(.*\)$/\1 = \1 or \2/p'
            } > "$tmp"
        else
            { adopt_model "$f"; echo
              awk 'started || !/^(--|[[:space:]]*$)/ { started = 1; print }' "$u/$f.lua"
            } > "$tmp"
        fi
        cat "$tmp" > "$u/$f.lua"; rm -f "$tmp"
        ok "user/$f.lua: + LegShell's $( [ "$f" = variables ] && echo "default values" || echo "$f" )"
    done
    info "${D}your files as they were: ${bak/#$HOME/\~}$N"
}

# One user/ model as this computer gets it, on stdout: monitors.lua with the
# monitors as they are now, inputs.lua with the keyboard layout (localectl).
model_of() {
    local f="$REPO/hypr/user/$1" monitors layout variant
    case "$1" in
    monitors.lua)
        monitors="$(current_monitors)"
        if [ -n "$monitors" ]; then
            sed '/^hl\.monitor/,$d' "$f"
            echo 'hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })   -- any other'
            echo; echo "-- As they were when install.sh wrote this file:"; echo "$monitors"
            return
        fi ;;
    inputs.lua)
        layout="$(localectl status 2>/dev/null | awk -F': *' '/X11 Layout/ { print $2 }')"
        variant="$(localectl status 2>/dev/null | awk -F': *' '/X11 Variant/ { print $2 }')"
        if [ -n "$layout" ]; then
            sed -e "s|kb_layout = \"us\",.*|kb_layout = \"$layout\",   -- from localectl when install.sh wrote this file|" \
                -e "${variant:+s|-- kb_variant = \"\",|kb_variant = \"$variant\",|}" "$f"
            return
        fi ;;
    esac
    cat "$f"
}

# The user/ files to keep equal to the models (Settings → LegShell → Hyprland
# files, or by hand): one name per line, "#" comments.
USER_SYNC="$CONFIG/legshell/user-sync"
user_sync_list() {
    [ -f "$USER_SYNC" ] || return 0
    sed -e 's/#.*//' -e 's/[[:space:]]//g' "$USER_SYNC" | grep -E '^[A-Za-z0-9_.-]+\.lua$' || true
}

# Your files in user/: copied from the models once, and from then on yours,
# except the ones in USER_SYNC: those are replaced by the model on every run
# (yours kept in $STATE/user-sync-<date>/).
user_files() {
    local f name dst tmp bak="" sync
    sync=" $(user_sync_list | tr '\n' ' ') "
    run mkdir -p "$HYPR/user"
    for f in "$REPO"/hypr/user/*.lua; do
        name="$(basename "$f")"; dst="$HYPR/user/$name"
        tmp="$(mktemp)"
        model_of "$name" > "$tmp"
        if [ ! -e "$dst" ]; then
            if [ "$DRY" = 1 ]; then info "would copy user/$name (model)"
            else install -m 644 "$tmp" "$dst"; ok "user/$name (model)"; fi
        elif [[ "$sync" == *" $name "* ]] && ! cmp -s "$tmp" "$dst"; then
            # Without Hyprland running, monitors.lua would lose your monitors
            if [ "$name" = monitors.lua ] && [ -z "$(current_monitors)" ]; then
                warn "user/monitors.lua: not synced (Hyprland isn't running, so the monitors can't be read)"
            elif [ "$DRY" = 1 ]; then
                info "would replace user/$name with the model (synced)"
            else
                [ -n "$bak" ] || { bak="$STATE/user-sync-$TS"; mkdir -p "$bak"; }
                cp -a "$dst" "$bak/$name"
                cat "$tmp" > "$dst"
                ok "user/$name: replaced by the model (synced; yours: ${bak/#$HOME/\~}/$name)"
            fi
        fi
        rm -f "$tmp"
    done
}

step "Hyprland ($MODE)"
if [ "$MODE" = full ]; then
    if is_link_to "$HYPR/hyprland.lua" "$REPO/hypr/hyprland.lua"; then
        ok "~/.config/hypr/hyprland.lua → already LegShell's"
    else
        if [ -d "$HYPR" ] && [ -n "$(ls -A "$HYPR" 2>/dev/null)" ]; then
            backup="$HYPR.bak-$TS"
            info "your current ~/.config/hypr is copied to ${backup/#$HOME/\~} (uninstall.sh puts it back)"
            run cp -a "$HYPR" "$backup"
            remember HYPR_BACKUP "$backup"
            # Only the entry files go; the rest (hypridle.conf, xdph.conf, scripts…) stays
            for f in hyprland.lua hyprland.conf; do [ -e "$HYPR/$f" ] && run rm -f "$HYPR/$f"; done
            [ -e "$HYPR/legshell" ] && [ ! -L "$HYPR/legshell" ] && run rm -rf "$HYPR/legshell"
            [ -n "$(find "$HYPR" -maxdepth 1 -mindepth 1 -not -name user -not -name '*.conf' -print -quit 2>/dev/null)" ] \
                && info "${D}(your old modules are still in ~/.config/hypr but nothing loads them now: move what you want into user/)$N"
        fi
        run mkdir -p "$HYPR"
        link "$REPO/hypr/hyprland.lua" "$HYPR/hyprland.lua"
    fi
    link "$REPO/hypr/legshell" "$HYPR/legshell"
    adopt_defaults
    user_files
else
    [ -f "$HYPR/hyprland.lua" ] && [ ! -L "$HYPR/hyprland.lua" ] \
        || die "--integrate needs your own ~/.config/hypr/hyprland.lua (a Lua config, Hyprland ≥ 0.57). With hyprland.conf, use the full install."
    link "$REPO/hypr/legshell" "$HYPR/legshell"
    if grep -qF -e "$BLOCK_BEGIN" "$HYPR/hyprland.lua"; then
        ok "hyprland.lua already loads legshell.integrate"
    else
        run cp -a "$HYPR/hyprland.lua" "$HYPR/hyprland.lua.bak-$TS"
        remember HYPR_FILE_BACKUP "$HYPR/hyprland.lua.bak-$TS"
        if [ "$DRY" = 0 ]; then
            printf '\n%s\nrequire("legshell.integrate")\n%s\n' "$BLOCK_BEGIN" "$BLOCK_END" >> "$HYPR/hyprland.lua"
        else
            info "${D}would add to the end of hyprland.lua: require(\"legshell.integrate\")$N"
        fi
        ok "hyprland.lua: + require(\"legshell.integrate\") (backup: hyprland.lua.bak-$TS)"
    fi
    info "${D}the launcher's Atalhos section lists LegShell's keys and ~/.config/hypr/user/binds.lua, not your other files$N"
fi

# Hyprland checks the result without applying it. On a real file inside
# ~/.config/hypr: given the link, it would follow it into the repo and load the
# repo's user/ models instead of your files.
if [ "$DRY" = 0 ] && command -v Hyprland >/dev/null; then
    check="$HYPR/.legshell-verify.lua"
    cat "$HYPR/hyprland.lua" > "$check"
    out="$(Hyprland --verify-config -c "$check" 2>&1)" || true
    rm -f "$check"
    if grep -q "config ok" <<<"$out"; then
        ok "Hyprland: config ok"
    else
        printf '%s\n' "$out" | grep -v '^\s*$' | grep -v DEBUG | tail -n 15 | sed 's/^/    /'
        die "Hyprland found errors in the config (above). Fix them, or undo with $REPO/uninstall.sh"
    fi
fi

# ===== 5. Services =====

step "Services"
for u in legshell.service cliphist-images.service; do
    if cmp -s "$REPO/systemd/$u" "$UNITS/$u"; then ok "$u: up to date"
    else run install -D -m 644 "$REPO/systemd/$u" "$UNITS/$u"; ok "$u: installed"; fi
done
# What was enabled before, so uninstall.sh leaves it that way
for u in cliphist hypridle; do
    was="$(systemctl --user is-enabled "$u.service" 2>/dev/null)" || true
    remember "WAS_ENABLED_${u^^}" "${was:-no}"
done
run systemctl --user daemon-reload
units=(legshell.service cliphist.service cliphist-images.service hypridle.service)
if [ "$START" = 1 ] && in_session; then
    run systemctl --user enable --now "${units[@]}"
    ok "enabled and started: ${units[*]}"
else
    run systemctl --user enable "${units[@]}"
    ok "enabled (they start with your next Hyprland session): ${units[*]}"
fi

# Things that would fight the shell (two bars, two notification servers...)
if systemctl --user is-enabled quickshell.service >/dev/null 2>&1; then
    warn "quickshell.service is enabled too: that's a second shell. Disable it: systemctl --user disable --now quickshell.service"
fi
# Noctalia: section 9 offers to turn it off (tools/migrate-noctalia.sh)
noctalia=0
if [ -n "$(pacman -Qq noctalia cachyos-hypr-noctalia noctalia-greeter 2>/dev/null)" ] || command -v noctalia >/dev/null \
    || [ -d "$CONFIG/noctalia" ]; then noctalia=1; fi
others=()
for p in noctalia waybar mako dunst swaync ags hyprpanel fnott; do
    [ "$p" = noctalia ] && [ "$noctalia" = 1 ] && [ "$UPDATE" = 0 ] && continue
    pgrep -x "$p" >/dev/null 2>&1 && others+=("$p")
done
[ "${#others[@]}" = 0 ] || warn "also running: ${others[*]} — stop them and take them out of your autostart (one bar and one notification server at a time)"

if [ "$UPDATE" = 0 ]; then
    sys=()
    for u in bluetooth.service power-profiles-daemon.service; do
        # (not enabled and not running: some start on demand through D-Bus)
        systemctl list-unit-files "$u" >/dev/null 2>&1 && ! systemctl is-enabled "$u" >/dev/null 2>&1 \
            && ! systemctl is-active "$u" >/dev/null 2>&1 && sys+=("$u")
    done
    if [ "${#sys[@]}" -gt 0 ] && ask "Enable ${sys[*]} (Bluetooth / power profiles in Hardware)?" y; then
        run sudo systemctl enable --now "${sys[@]}"
    fi
fi

# The shell starts with graphical-session.target, which uwsm brings up
if in_session && ! systemctl --user is-active graphical-session.target >/dev/null 2>&1; then
    warn "this session has no graphical-session.target: log in through \"Hyprland (uwsm-managed)\" or the shell won't start by itself"
fi

# ===== 6. NVIDIA-only PCs =====

if [ "$UPDATE" = 0 ] && [ -d /sys/module/nvidia ] && [ ! -d /sys/module/i915 ] && [ ! -d /sys/module/xe ] && [ ! -d /sys/module/amdgpu ]; then
    envf="$CONFIG/uwsm/env"
    if ! grep -qs "GBM_BACKEND=nvidia-drm" "$envf"; then
        step "NVIDIA"
        if ask "Only an NVIDIA GPU here: add GBM_BACKEND/EGL_PLATFORM to ~/.config/uwsm/env?" y; then
            run mkdir -p "$(dirname "$envf")"
            [ "$DRY" = 1 ] || printf '\n# LegShell (install.sh): NVIDIA-only PC\nexport GBM_BACKEND=nvidia-drm\nexport EGL_PLATFORM=wayland\n' >> "$envf"
            remember NVIDIA_ENV 1
            ok "added (takes effect at your next login)"
        fi
    fi
fi

# ===== 7. Login screen =====

if [ "$GREETER" = 1 ] && ! command -v greetd >/dev/null && [ "$DRY" = 0 ]; then
    step "Login screen (greetd)"
    warn "greetd isn't installed (packages.txt [greeter]): login screen skipped. Later: $REPO/install.sh --greeter"
elif [ "$GREETER" = 1 ]; then
    step "Login screen (greetd)"
    [ -w "$GREETER_DIR" ] || run sudo "$REPO/greeter/install.sh"
    run "$REPO/greeter/update.sh"
    # (asked a moment ago whether to install it: a yes then is the default now)
    if grep -qs 'qs-greeter/session.sh' /etc/greetd/config.toml; then
        ok "greetd already uses it"
    elif ask "Make greetd use it? (after a reboot; your current one is backed up)" "$([ "$GREETER_ASKED" = 1 ] && echo y || echo n)"; then
        run sudo "$REPO/greeter/install.sh" enable
        remember GREETER_ENABLED 1
        info "if it doesn't come up: Ctrl+Alt+F2, log in, sudo $REPO/greeter/install.sh disable && sudo systemctl restart greetd"
    else
        info "later: sudo $REPO/greeter/install.sh enable"
    fi
    # greetd only shows it if greetd is the login manager (not sddm, gdm...):
    # switching is left to you (it means turning the current one off)
    if ! systemctl is-enabled greetd >/dev/null 2>&1; then
        dm="$(readlink /etc/systemd/system/display-manager.service 2>/dev/null || true)"; dm="${dm##*/}"; dm="${dm%.service}"
        warn "greetd isn't your login manager${dm:+ ($dm is)}: until it is, the login screen won't show up. To switch:"
        info "  sudo systemctl disable ${dm:-<your login manager>} && sudo systemctl enable greetd   (then reboot)"
    fi
elif [ -w "$GREETER_DIR" ]; then
    step "Login screen"
    run "$REPO/greeter/update.sh"
fi

# ===== 8. Apply =====

remember INSTALLED "$(date -Iseconds)"
REC[VERSION]="$(git -C "$REPO" describe --always --tags 2>/dev/null || echo unknown)"
REC[UPDATED]="$(date -Iseconds)"
save_record

if in_session; then
    step "Applying"
    if [ "$DRY" = 1 ]; then run hyprctl reload; else hyprctl reload >/dev/null; ok "Hyprland reloaded"; fi
    if [ "$UPDATE" = 1 ] && [ "$START" = 1 ]; then run systemctl --user restart legshell.service; ok "shell restarted"; fi
    if [ "$MODE" = integrate ] && [ "$DRY" = 0 ]; then
        sleep 0.5
        # Same modifiers + key twice, outside submaps (hyprctl binds: one block per bind)
        clashes="$(hyprctl binds 2>/dev/null | awk '
            function mods(m,   out) {
                if (int(m / 64) % 2) out = out "SUPER + "
                if (int(m / 4) % 2)  out = out "CTRL + "
                if (int(m / 8) % 2)  out = out "ALT + "
                if (m % 2)           out = out "SHIFT + "
                return out
            }
            /^\tmodmask:/ { m = $2 } /^\tsubmap:/ { s = $2 }
            /^\tkey:/ { k = $0; sub(/^\tkey: */, "", k) }
            /^$/ { if (k != "" && s == "") n[(k ~ /\+/ ? k : mods(m) k)]++; m = s = k = "" }
            END { for (x in n) if (n[x] > 1) print x }' | sort)"
        if [ -n "$clashes" ]; then
            warn "keys bound twice (by you and by LegShell): move yours to another key"
            printf '%s\n' "$clashes" | sed 's/^/      /'
        fi
    fi
fi

# ===== 9. Coming from Noctalia =====

# Turning it off (its autostart, keys and rules in ~/.config/hypr, the apps'
# colors) needs LegShell running, or there'd be no bar. Removing the packages
# is a second run, after logging in through the new login screen.
if [ "$noctalia" = 1 ] && [ "$UPDATE" = 0 ]; then
    step "Noctalia"
    if [ "$DRY" = 0 ] && [ "$(systemctl --user is-active legshell 2>/dev/null)" != active ]; then
        info "it's installed here: once LegShell is running, turn it off with"
        info "  $REPO/tools/migrate-noctalia.sh   (docs/install.md §4.10)"
    elif ask "Noctalia is installed: turn it off now? (tools/migrate-noctalia.sh: it backs up what it changes)" y; then
        margs=(); [ "$DRY" = 1 ] && margs+=(--dry-run); [ "$YES" = 1 ] && margs+=(--yes)
        "$REPO/tools/migrate-noctalia.sh" "${margs[@]}" || warn "tools/migrate-noctalia.sh stopped: run it again once you've looked at the message above"
    else
        info "later: $REPO/tools/migrate-noctalia.sh   (docs/install.md §4.10)"
    fi
fi

step "Done"
info "Logs: journalctl --user -u legshell -f      Settings: Super+Z      Keys: Super+Space, then ?"
info "Other apps' colors (GTK, Qt, kitty…): docs/usage.md, \"Other apps' colors\""
in_session || info "Log in through \"Hyprland (uwsm-managed)\": the shell starts with it"
[ "$DRY" = 1 ] && warn "dry run: nothing was changed"
exit 0
