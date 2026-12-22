#!/usr/bin/env bash
# One-off, for machines still on the layout from before LegShell:
#   ~/.config/quickshell          the repo itself (qs, quickshell.service)
#   ~/.config/hypr/config/*.lua   Hyprland, required by ~/.config/hypr/hyprland.lua
# Moves them to LegShell's layout. Run it from a NEW clone (don't git pull
# the old ~/.config/quickshell: main moved the shell into shell/):
#
#   git clone https://github.com/Bernardo-Hack/LegShell.git ~/.local/share/legshell
#   ~/.local/share/legshell/tools/migrate-old-layout.sh [--dry-run] [install.sh options]
#
# 1. stops and removes quickshell.service (a copy is kept)
# 2. copies the shell's settings to its new state folder (by-shell/legshell)
# 3. moves the old repo to ~/.config/quickshell.bak-<date>
# 4. writes ~/.config/hypr/user/ from your old config/: monitors, inputs,
#    layouts, workspaces, variables whole; autostart without the line LegShell
#    already runs; the active lines of environment.lua into overrides.lua
# 5. runs install.sh (full mode: backs up ~/.config/hypr, links LegShell's)
# 6. lists the lines only in your old binds/windowrules/decorations/... —
#    your own keys and rules, to move into user/ by hand
# Undo: the undo.sh it writes (path printed at the end).
set -euo pipefail

REPO="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
OLD_QS="$CONFIG/quickshell"
HYPR="$CONFIG/hypr"
OLD_HYPR="$HYPR/config"
UNITS="$CONFIG/systemd/user"
QS_STATE="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/by-shell"
QS_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell/by-shell"
TS="$(date +%Y%m%d-%H%M%S)"
MIG="${XDG_STATE_HOME:-$HOME/.local/state}/legshell/migration-$TS"

DRY=0
for arg in "$@"; do [ "$arg" = --dry-run ] && DRY=1; done

if [ -t 1 ]; then B=$'\e[1m' G=$'\e[32m' Y=$'\e[33m' R=$'\e[31m' D=$'\e[2m' N=$'\e[0m'; else B="" G="" Y="" R="" D="" N=""; fi
step() { printf '\n%s==> %s%s\n' "$B" "$*" "$N"; }
ok()   { printf '  %s✓%s %s\n' "$G" "$N" "$*"; }
info() { printf '  %s\n' "$*"; }
warn() { printf '  %s!%s %s\n' "$Y" "$N" "$*"; }
die()  { printf '%serror:%s %s\n' "$R" "$N" "$*" >&2; exit 1; }
run()  { if [ "$DRY" = 1 ]; then printf '  %swould run:%s %s\n' "$D" "$N" "$*"; else "$@"; fi; }
# Writes stdin to a file, or only says so with --dry-run
write() { if [ "$DRY" = 1 ]; then cat >/dev/null; printf '  %swould write:%s %s\n' "$D" "$N" "$1"; else cat > "$1"; fi; }

# ===== Is this the old layout? =====

[ "$(id -u)" != 0 ] || die "run it as your user"
[ -f "$REPO/install.sh" ] && [ -f "$REPO/shell/shell.qml" ] || die "run it from the new LegShell clone (install.sh not found in $REPO)"
[ -f "$OLD_QS/shell.qml" ] && [ ! -L "$OLD_QS" ] \
    || die "no old shell in ${OLD_QS/#$HOME/\~} (shell.qml there): nothing to migrate — use install.sh"
[ "$(readlink -f "$OLD_QS")" != "$(readlink -f "$REPO")" ] || die "the new clone can't be ${OLD_QS/#$HOME/\~} itself: clone it to ~/.local/share/legshell"
[ -d "$OLD_HYPR" ] && [ -f "$HYPR/hyprland.lua" ] && [ ! -L "$HYPR/hyprland.lua" ] \
    || die "no old Hyprland config (${OLD_HYPR/#$HOME/\~}/*.lua + hyprland.lua) found"

printf '%sMigrating to LegShell%s\n' "$B" "$N"
[ "$DRY" = 1 ] && warn "dry run: nothing will change"
run mkdir -p "$MIG"

# ===== Undo (written first: it also undoes a run that stopped halfway) =====

had_user=0; [ ! -d "$HYPR/user" ] || had_user=1   # (undo.sh removes user/ only if it's ours)

if [ "$DRY" = 0 ]; then
    cat > "$MIG/undo.sh" <<EOF
#!/usr/bin/env bash
# Undoes tools/migrate-old-layout.sh of $TS: LegShell out (uninstall.sh puts
# your old ~/.config/hypr back), the old repo and quickshell.service back.
set -eu
"$REPO/uninstall.sh" --yes || true   # (nothing to do if install.sh didn't get to run)
# user/ was written here before install.sh backed up ~/.config/hypr: not part of the old
# config (LegShell's copy, with it, is in ~/.config/hypr.legshell-*)
[ "$had_user" = 1 ] || rm -rf "$HYPR/user"
if [ -d "$OLD_QS.bak-$TS" ]; then
    rm -f "$OLD_QS/legshell"; rmdir "$OLD_QS" 2>/dev/null || true
    [ ! -e "$OLD_QS" ] || { echo "$OLD_QS still exists: move it away, then run this again" >&2; exit 1; }
    mv "$OLD_QS.bak-$TS" "$OLD_QS"
fi
if [ -f "$MIG/quickshell.service" ]; then
    install -D -m 644 "$MIG/quickshell.service" "$UNITS/quickshell.service"
    systemctl --user daemon-reload
    systemctl --user enable --now quickshell.service
fi
[ -z "\${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || hyprctl reload >/dev/null
echo "back to the old layout (the shell's settings from LegShell stay in by-shell/legshell)"
EOF
    chmod +x "$MIG/undo.sh"
fi

# Your own work in the old repo: kept in the backup, but say so
if git -C "$OLD_QS" rev-parse --git-dir >/dev/null 2>&1; then
    [ -z "$(git -C "$OLD_QS" status --porcelain)" ] || warn "the old repo has uncommitted changes: they stay in ${OLD_QS/#$HOME/\~}.bak-$TS"
    ahead="$(git -C "$OLD_QS" rev-list --count '@{upstream}..HEAD' 2>/dev/null || echo 0)"
    [ "$ahead" = 0 ] || warn "the old repo has $ahead commit(s) not pushed: they stay in ${OLD_QS/#$HOME/\~}.bak-$TS"
fi

# ===== 1. The old service =====

step "Old shell (quickshell.service)"
if [ -f "$UNITS/quickshell.service" ]; then
    run cp -a "$UNITS/quickshell.service" "$MIG/quickshell.service"
    run systemctl --user disable --now quickshell.service
    run rm -f "$UNITS/quickshell.service"
    run systemctl --user daemon-reload
    ok "stopped and removed (copy: ${MIG/#$HOME/\~}/quickshell.service)"
else
    warn "no ~/.config/systemd/user/quickshell.service: if the old shell starts some other way (exec in Hyprland's autostart), it goes with the old config"
fi

# ===== 2. Settings =====

# The state folder is named after the md5 of the config's shell.qml path
old_id="$(printf %s "$OLD_QS/shell.qml" | md5sum | cut -d' ' -f1)"
step "Settings (by-shell/$old_id → by-shell/legshell)"
for base in "$QS_STATE" "$QS_CACHE"; do
    if [ ! -d "$base/$old_id" ]; then
        info "${D}${base/#$HOME/\~}/$old_id: not there, skipped$N"
    elif [ -e "$base/legshell" ]; then
        warn "${base/#$HOME/\~}/legshell already exists: kept as it is (the old one stays in $old_id)"
    else
        run cp -a "$base/$old_id" "$base/legshell"
        ok "${base/#$HOME/\~}/legshell"
    fi
done

# ===== 3. The old repo =====

step "Old repo"
run mv "$OLD_QS" "$OLD_QS.bak-$TS"
ok "${OLD_QS/#$HOME/\~} → ${OLD_QS/#$HOME/\~}.bak-$TS"

# ===== 4. Your files in user/ =====

step "Your Hyprland files → ~/.config/hypr/user"
run mkdir -p "$HYPR/user"
from() { printf -- '-- (from your old config/%s, by tools/migrate-old-layout.sh)\n\n' "$1"; }

# Same format as LegShell's user/ files: copied whole
for name in monitors inputs layouts workspaces variables; do
    src="$OLD_HYPR/$name.lua" dst="$HYPR/user/$name.lua"
    if [ ! -f "$src" ]; then continue; fi
    if [ -e "$dst" ]; then warn "user/$name.lua already exists: kept"; continue; fi
    { from "$name.lua"; cat "$src"; } | write "$dst"
    ok "user/$name.lua"
done

# autostart: without dbus-update-activation-environment (legshell/autostart.lua runs it)
if [ -f "$OLD_HYPR/autostart.lua" ] && [ ! -e "$HYPR/user/autostart.lua" ]; then
    { from autostart.lua; grep -v 'dbus-update-activation-environment' "$OLD_HYPR/autostart.lua"; } | write "$HYPR/user/autostart.lua"
    ok "user/autostart.lua"
fi

# environment.lua isn't a LegShell file: its active lines (hl.env...) go to overrides.lua
if [ -f "$OLD_HYPR/environment.lua" ] && [ ! -e "$HYPR/user/overrides.lua" ]; then
    envlines="$(grep -v '^[[:space:]]*\(--.*\)\?$' "$OLD_HYPR/environment.lua" || true)"
    if [ -n "$envlines" ]; then
        { cat "$REPO/hypr/user/overrides.lua"; printf '\n-- From your old config/environment.lua:\n%s\n' "$envlines"; } | write "$HYPR/user/overrides.lua"
        ok "user/overrides.lua: + $(printf '%s\n' "$envlines" | wc -l) line(s) from environment.lua"
    fi
fi

# ===== 5. install.sh =====

step "install.sh"
args=(--full)
for arg in "$@"; do args+=("$arg"); done
if ! "$REPO/install.sh" "${args[@]}"; then
    warn "install.sh stopped. What this script did so far is undone by: bash ${MIG/#$HOME/\~}/undo.sh"
fi

# ===== 6. What's left: your own lines =====

# Lines only in your old file, not in LegShell's equivalent (spacing ignored;
# comments, blanks and the shell's own keys — "qs ipc call", qsCall — left out)
only_in_old() {
    local old="$1"; shift
    [ -f "$old" ] || return 0
    local norm='s/^[[:space:]]*//; s/[[:space:]]*$//; s/[[:space:]]\{1,\}/ /g'
    grep -v '^[[:space:]]*\(--.*\)\?$' "$old" | sed "$norm" | grep -v 'qs \(-c legshell \)\?ipc call\|qsCall' \
        | grep -vxF -f <(cat "$@" | sed "$norm") || true
}

review="$MIG/review.txt"
out="$review"; [ "$DRY" = 0 ] || out=/dev/null
{
    echo "Lines only in your old Hyprland files (~/.config/hypr.bak-$TS/config, also kept in"
    echo "~/.config/hypr/config): what's yours goes into the same files in ~/.config/hypr/user/"
    echo "(binds.lua, rules.lua, decorations.lua, animations.lua, misc.lua), which start as LegShell's."
    echo "Lines that only differ in spacing or values show up too."
    for pair in "binds:user/binds.lua legshell/shell.lua" "windowrules:user/rules.lua legshell/rules.lua legshell/shell.lua" \
                "decorations:user/decorations.lua" "animations:user/animations.lua" "misc:user/misc.lua legshell/shell.lua"; do
        name="${pair%%:*}"; files=(); for f in ${pair#*:}; do files+=("$REPO/hypr/$f"); done
        lines="$(only_in_old "$OLD_HYPR/$name.lua" "${files[@]}")"
        [ -n "$lines" ] || continue
        printf '\n===== config/%s.lua (%s line(s); LegShell: %s)\n%s\n' "$name" "$(printf '%s\n' "$lines" | wc -l)" "${pair#*:}" "$lines"
    done
} > "$out"

step "Your own keys and rules"
if [ "$DRY" = 0 ] && [ -f "$review" ] && grep -q '^=====' "$review"; then
    grep '^=====' "$review" | sed 's/^===== /  /'
    info "the lines: ${review/#$HOME/\~}"
    info "move what's yours into ~/.config/hypr/user/, then: hyprctl reload"
elif [ "$DRY" = 0 ]; then
    ok "nothing in your old binds/rules/look that LegShell doesn't have"
fi

step "Migration done"
[ "$DRY" = 1 ] && warn "dry run: nothing was changed" || info "undo everything: bash ${MIG/#$HOME/\~}/undo.sh"
info "the old repo: ${OLD_QS/#$HOME/\~}.bak-$TS — delete it once all is well"
exit 0
