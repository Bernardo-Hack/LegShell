#!/bin/sh
# Copies the shell (and what the login screen needs) to /var/lib/qs-greeter,
# where the "greeter" user can read it. No sudo needed (the folder is yours,
# see install.sh). Run it again after changing the shell, so the login screen
# gets the changes:
#
#   <legshell>/greeter/update.sh        (install.sh / update.sh run it)
#
# (The look — colors, wallpaper, radius, language — is synced on its own by
# shell/services/GreeterSync.qml; this is for the CODE.)
set -eu

SRC="$(cd "$(dirname "$0")/.." && pwd)"
DIR=/var/lib/qs-greeter

if [ ! -w "$DIR" ]; then
    echo "$DIR doesn't exist or isn't writable: run first   sudo $SRC/greeter/install.sh" >&2
    exit 1
fi

# The shell's code
rsync -a --delete "$SRC/shell/" "$DIR/shell/"

# Hyprland for the login screen + your monitor layout
mkdir -p "$DIR/hypr"
install -m 644 "$SRC/greeter/hyprland.lua" "$DIR/hypr/hyprland.lua"
# (yours: ~/.config/hypr/user/; none = an empty file, every monitor at its default)
HYPR_USER="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/user"
for f in variables monitors; do
    if [ -f "$HYPR_USER/$f.lua" ]; then install -m 644 "$HYPR_USER/$f.lua" "$DIR/hypr/$f.lua"
    else : > "$DIR/hypr/$f.lua"; chmod 644 "$DIR/hypr/$f.lua"; fi
done
install -m 755 "$SRC/greeter/session.sh" "$DIR/session.sh"

# Your cursor theme, if it lives in your home
for d in "$HOME/.local/share/icons/Bibata-Modern-Ice" "$HOME/.icons/Bibata-Modern-Ice"; do
    if [ -d "$d" ]; then
        mkdir -p "$DIR/icons"
        rsync -a --delete "$d/" "$DIR/icons/Bibata-Modern-Ice/"
        break
    fi
done

# Readable by the greeter
chmod -R a+rX "$DIR/shell" "$DIR/hypr" "$DIR/icons" 2>/dev/null || true

echo "ok: login screen updated in $DIR"
