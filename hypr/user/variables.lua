-- Your variables. Loaded first: your other files (binds, decorations, misc...)
-- use them, and the login screen copies this file too.

-- Apps for Super+Return / E / T / C / W (user/binds.lua)
TERMINAL     = "kitty"
FILE_MANAGER = "dolphin"
BROWSER      = "firefox"
EDITOR       = "code"
CALCULATOR   = "gnome-calculator"

-- Monitors, by name (hyprctl monitors), for your monitors.lua / workspaces.lua
-- MONITOR1 = "DP-1"
-- MONITOR2 = "HDMI-A-1"

-- Window borders and glow (user/decorations.lua, user/misc.lua)
BORDER_ACTIVE   = "rgba(ffffff99)"
BORDER_INACTIVE = "rgba(676767ff)"
GLOW_COLOR      = BORDER_ACTIVE

-- Prefix of the programs your binds start: through uwsm when it's installed
-- (decided when it runs: Hyprland's Lua can't run commands). Use
-- LAUNCH = "uwsm app -- " (or "") to skip the check.
LAUNCH = [[sh -c 'if command -v uwsm >/dev/null; then exec uwsm app -- "$@"; else exec "$@"; fi' sh ]]
