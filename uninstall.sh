#!/usr/bin/env bash
# Undoes install.sh, from its record (~/.local/state/legshell/install.env):
#   - stops and removes legshell.service and cliphist-images.service
#     (cliphist and hypridle go back to how they were before)
#   - removes the links to the repo; a full install gets your old
#     ~/.config/hypr back (LegShell's, with your user/ files, is kept aside);
#     an --integrate install loses its require line
#   - the NVIDIA lines it added to ~/.config/uwsm/env; the login screen, if
#     install.sh switched greetd to it (asks first)
# It keeps: the packages, the repo folder, the shell's settings (--purge
# removes those too).
#
#   ~/.local/share/legshell/uninstall.sh [--dry-run] [--yes] [--purge]
set -euo pipefail

REPO="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
HYPR="$CONFIG/hypr"
QS_LINK="$CONFIG/quickshell/legshell"
UNITS="$CONFIG/systemd/user"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/legshell"
RECORD="$STATE/install.env"
TS="$(date +%Y%m%d-%H%M%S)"
GREETER_DIR="${LEGSHELL_GREETER_DIR:-/var/lib/qs-greeter}"
BLOCK_BEGIN="-- >>> LegShell (install.sh --integrate; uninstall.sh removes this block)"
BLOCK_END="-- <<< LegShell"

DRY=0 YES=0 PURGE=0
for arg in "$@"; do
    case "$arg" in
        --dry-run) DRY=1 ;;
        --yes|-y) YES=1 ;;
        --purge) PURGE=1 ;;
        -h|--help) sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option: $arg (see --help)" >&2; exit 1 ;;
    esac
done

if [ -t 1 ]; then B=$'\e[1m' G=$'\e[32m' Y=$'\e[33m' R=$'\e[31m' D=$'\e[2m' N=$'\e[0m'; else B="" G="" Y="" R="" D="" N=""; fi
step() { printf '\n%s==> %s%s\n' "$B" "$*" "$N"; }
ok()   { printf '  %s✓%s %s\n' "$G" "$N" "$*"; }
info() { printf '  %s\n' "$*"; }
warn() { printf '  %s!%s %s\n' "$Y" "$N" "$*"; }
die()  { printf '%serror:%s %s\n' "$R" "$N" "$*" >&2; exit 1; }
run() { if [ "$DRY" = 1 ]; then printf '  %swould run:%s %s\n' "$D" "$N" "$*"; else "$@"; fi; }
ask() {
    local def="$2" reply
    if [ "$YES" = 1 ] || [ ! -t 0 ]; then [ "$def" = y ]; return; fi
    read -r -p "  $1 [$([ "$def" = y ] && echo Y/n || echo y/N)] " reply || reply=""
    reply="${reply:-$def}"
    [[ "$reply" =~ ^[YySs] ]]
}
in_session() { [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null; }
is_link_to() { [ -L "$1" ] && [ "$(readlink -f "$1")" = "$(readlink -f "$2")" ]; }

[ "$(id -u)" != 0 ] || die "run it as your user, not root"

declare -A REC=()
if [ -f "$RECORD" ]; then
    while IFS='=' read -r k v; do
        [[ "$k" =~ ^[A-Z_]+$ ]] || continue
        v="${v#\'}"; REC[$k]="${v%\'}"
    done < "$RECORD"
fi

# No record (installed by hand, or an old install.sh): told by the links
MODE="${REC[MODE]:-}"
if [ -z "$MODE" ]; then
    if is_link_to "$HYPR/hyprland.lua" "$REPO/hypr/hyprland.lua"; then MODE=full
    elif grep -qsF -e "$BLOCK_BEGIN" "$HYPR/hyprland.lua"; then MODE=integrate
    elif is_link_to "$QS_LINK" "$REPO/shell"; then MODE=shell-only
    else die "LegShell doesn't look installed here (no record in $RECORD, no links to $REPO)"; fi
    warn "no install record: going by the links (mode: $MODE)"
fi

printf '%sUninstalling LegShell%s (%s)\n' "$B" "$N" "$MODE"
[ "$DRY" = 1 ] && warn "dry run: nothing will change"

# What happens to ~/.config/hypr, said before asking
backup="${REC[HYPR_BACKUP]:-}"
if [ "$MODE" = full ]; then
    if [ -n "$backup" ] && [ -d "$backup" ]; then
        info "~/.config/hypr goes back to your backup ${backup/#$HOME/\~}; LegShell's (with your user/ files) is kept in ~/.config/hypr.legshell-$TS"
    else
        warn "there's no backup of your old Hyprland config: ~/.config/hypr is moved to ~/.config/hypr.legshell-$TS and Hyprland starts with its default config"
    fi
fi
ask "Uninstall?" y || { echo "nothing changed"; exit 0; }

# ===== Services =====

step "Services"
for u in legshell.service cliphist-images.service; do
    if [ -e "$UNITS/$u" ]; then
        run systemctl --user disable --now "$u" 2>/dev/null || true
        run rm -f "$UNITS/$u"
        ok "$u: stopped and removed"
    fi
done
for u in cliphist hypridle; do
    was="${REC[WAS_ENABLED_${u^^}]:-}"
    if [ -n "$was" ] && [ "$was" != enabled ]; then
        run systemctl --user disable --now "$u.service" 2>/dev/null || true
        ok "$u.service: disabled again (it wasn't before LegShell)"
    fi
done
run systemctl --user daemon-reload

# ===== Shell =====

step "Shell"
if is_link_to "$QS_LINK" "$REPO/shell"; then
    run rm -f "$QS_LINK"
    ok "${QS_LINK/#$HOME/\~} removed"
    [ "$DRY" = 1 ] || rmdir "$CONFIG/quickshell" 2>/dev/null || true
fi

# ===== Hyprland =====

step "Hyprland"
case "$MODE" in
full)
    if [ -d "$HYPR" ]; then
        run mv "$HYPR" "$HYPR.legshell-$TS"
        ok "LegShell's config kept in ~/.config/hypr.legshell-$TS"
    fi
    if [ -n "$backup" ] && [ -d "$backup" ]; then
        run mv "$backup" "$HYPR"
        ok "your config from before is back (${backup/#$HOME/\~} → ~/.config/hypr)"
        # The links there point into the moved folder's user/: nothing to fix, they were yours
    fi
    ;;
integrate)
    if grep -qsF -e "$BLOCK_BEGIN" "$HYPR/hyprland.lua"; then
        if [ "$DRY" = 0 ]; then
            awk -v b="$BLOCK_BEGIN" -v e="$BLOCK_END" '
                $0 == b { skip = 1; held = 0; next }      # (and the blank line before it)
                skip { if ($0 == e) skip = 0; next }
                { if (held) print ""; held = 0 }
                $0 == "" { held = 1; next }
                { print }
                END { if (held) print "" }' "$HYPR/hyprland.lua" > "$HYPR/hyprland.lua.tmp-legshell"
            mv "$HYPR/hyprland.lua.tmp-legshell" "$HYPR/hyprland.lua"
        fi
        ok "hyprland.lua: require(\"legshell.integrate\") removed"
    fi
    if is_link_to "$HYPR/legshell" "$REPO/hypr/legshell"; then run rm -f "$HYPR/legshell"; ok "~/.config/hypr/legshell removed"; fi
    ;;
esac

# ===== The rest =====

envf="$CONFIG/uwsm/env"
if [ "${REC[NVIDIA_ENV]:-}" = 1 ] && grep -qs "# LegShell (install.sh)" "$envf"; then
    step "NVIDIA"
    [ "$DRY" = 1 ] || sed -i '/^# LegShell (install.sh): NVIDIA-only PC$/,/^export EGL_PLATFORM=wayland$/d' "$envf"
    ok "lines removed from ~/.config/uwsm/env"
fi

if [ "${REC[GREETER_ENABLED]:-}" = 1 ] && grep -qs 'qs-greeter/session.sh' /etc/greetd/config.toml; then
    step "Login screen"
    if ask "greetd uses LegShell's login screen: switch it back to the previous one? (after a reboot)" y; then
        run sudo "$REPO/greeter/install.sh" disable
    else
        warn "kept: the login screen keeps working from /var/lib/qs-greeter"
    fi
fi
[ -d "$GREETER_DIR" ] && info "${D}(the login screen's copy stays in $GREETER_DIR: sudo rm -rf it once greetd doesn't use it)$N"

QS_STATE="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/by-shell/legshell"
QS_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell/by-shell/legshell"
if [ "$PURGE" = 1 ]; then
    step "Settings"
    run rm -rf "$QS_STATE" "$QS_CACHE"
    ok "the shell's settings and cache removed"
fi

if [ "$DRY" = 0 ] && [ -f "$RECORD" ]; then mv "$RECORD" "$RECORD.uninstalled-$TS"; fi

if in_session; then
    if [ "$DRY" = 1 ]; then run hyprctl reload; else hyprctl reload >/dev/null; ok "Hyprland reloaded"; fi
fi

step "Done"
[ "$PURGE" = 1 ] || info "kept: the shell's settings (${QS_STATE/#$HOME/\~}; --purge removes them)"
info "kept: the packages (packages.txt lists them) and this folder: rm -rf $REPO"
[ "$DRY" = 1 ] && warn "dry run: nothing was changed"
exit 0
