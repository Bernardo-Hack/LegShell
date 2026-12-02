#!/bin/sh
# What greetd runs (as the "greeter" user) to show the login screen:
# a minimal Hyprland (greeter/hyprland.lua) that runs the Quickshell greeter.
# Set in /etc/greetd/config.toml by greeter/install.sh enable.
#
# Logs: journalctl -t qs-greeter   (debug: QS_GREETER_LOG=/tmp/qs-greeter.log)
set -eu

DIR=/var/lib/qs-greeter

# Quickshell and Hyprland write cache/state: keep them in the greeter's own folder
export XDG_CACHE_HOME="$DIR/state/cache"
export XDG_STATE_HOME="$DIR/state/state"
export XDG_DATA_HOME="$DIR/state/data"
export XDG_CONFIG_HOME="$DIR/state/config"

# greetd's PAM session may not give the greeter a runtime dir
if [ -z "${XDG_RUNTIME_DIR:-}" ] || [ ! -w "${XDG_RUNTIME_DIR}" ]; then
    XDG_RUNTIME_DIR="/tmp/qs-greeter-runtime-$(id -u)"
    mkdir -p "$XDG_RUNTIME_DIR"
    chmod 700 "$XDG_RUNTIME_DIR"
    export XDG_RUNTIME_DIR
fi
unset WAYLAND_DISPLAY

# NVIDIA-only PCs: the same variables CachyOS's /etc/profile.d/Hyprland.sh sets
# for the user session (this script isn't a login shell, so it never reads it)
if [ -d /sys/module/nvidia ] && [ ! -d /sys/module/i915 ] && [ ! -d /sys/module/amdgpu ]; then
    export GBM_BACKEND=nvidia-drm
    export EGL_PLATFORM=wayland
fi

if [ -n "${QS_GREETER_LOG:-}" ]; then
    exec >>"$QS_GREETER_LOG" 2>&1
    exec dbus-run-session -- start-hyprland -- -c "$DIR/hypr/hyprland.lua"
fi

# Output to the journal (and not painted on the text console)
exec systemd-cat -t qs-greeter dbus-run-session -- start-hyprland -- -c "$DIR/hypr/hyprland.lua"
