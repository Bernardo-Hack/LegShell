#!/bin/sh
# Login screen (greetd) — the parts that need root. Run with sudo FROM YOUR USER:
#
#   sudo ~/.config/quickshell/greeter/install.sh           1. creates /var/lib/qs-greeter
#   ~/.config/quickshell/greeter/update.sh                 2. copies the shell there (no sudo)
#   sudo ~/.config/quickshell/greeter/install.sh enable    3. greetd starts using it
#   sudo ~/.config/quickshell/greeter/install.sh disable      back to the previous login screen
#
# enable/disable only edit /etc/greetd/config.toml. greetd reads it only when it
# starts, so they take effect after a REBOOT (or: log out, Ctrl+Alt+F2, log in
# there and run sudo systemctl restart greetd). Do NOT restart greetd from inside
# your graphical session: it ends it.
# If the new login screen fails: Ctrl+Alt+F2, log in on the text console, run
#   sudo ~/.config/quickshell/greeter/install.sh disable && sudo systemctl restart greetd
set -eu

DIR=/var/lib/qs-greeter
CONF=/etc/greetd/config.toml
BACKUP="$CONF.before-qs-greeter"

[ "$(id -u)" = 0 ] || { echo "run it with sudo" >&2; exit 1; }
OWNER="${SUDO_USER:-}"
[ -n "$OWNER" ] && [ "$OWNER" != root ] || { echo "run it with sudo from your own user (not as root)" >&2; exit 1; }

# The user greetd runs the login screen as (user = "..." under [default_session])
GREETER=$(sed -n '/^\[default_session\]/,/^\[/ s/^[[:space:]]*user[[:space:]]*=[[:space:]]*"\(.*\)".*/\1/p' "$CONF" | head -n 1)
GREETER="${GREETER:-greeter}"

case "${1:-setup}" in
setup)
    # Yours (the shell syncs your look here, update.sh copies the code), readable by all
    install -d -m 755 -o "$OWNER" -g "$GREETER" "$DIR"
    # The greeter's own (cache, remembered user/session)
    install -d -m 700 -o "$GREETER" -g "$GREETER" "$DIR/state"
    echo "ok: $DIR created (owner $OWNER, greeter user $GREETER)."
    echo "next: run $(dirname "$0")/update.sh (no sudo), then sudo $0 enable"
    ;;
enable)
    [ -x "$DIR/session.sh" ] || { echo "$DIR/session.sh missing: run update.sh first" >&2; exit 1; }
    [ -e "$BACKUP" ] || cp "$CONF" "$BACKUP"
    sed -i '/^\[default_session\]/,/^\[/ s|^[[:space:]]*command[[:space:]]*=.*|command = "/var/lib/qs-greeter/session.sh"|' "$CONF"
    echo "ok: greetd will use the Quickshell login screen after a reboot (backup: $BACKUP)"
    grep -n 'command' "$CONF"
    ;;
disable)
    [ -e "$BACKUP" ] || { echo "no backup at $BACKUP" >&2; exit 1; }
    cp "$BACKUP" "$CONF"
    echo "ok: $CONF restored from $BACKUP (takes effect when greetd restarts: reboot)"
    grep -n 'command' "$CONF"
    ;;
*)
    echo "usage: sudo $0 [setup|enable|disable]" >&2
    exit 1
    ;;
esac
