-- LegShell defaults for the variables the other files use. Set your own in
-- user/variables.lua (loaded before this file): only what's missing gets a
-- value here.

-- Apps (Super+Return, Super+E, Super+T, Super+C, Super+W)
TERMINAL     = TERMINAL     or "kitty"
FILE_MANAGER = FILE_MANAGER or "dolphin"
BROWSER      = BROWSER      or "firefox"
EDITOR       = EDITOR       or "code"
CALCULATOR   = CALCULATOR   or "gnome-calculator"

-- Window borders and glow
BORDER_ACTIVE   = BORDER_ACTIVE   or "rgba(ffffff99)"
BORDER_INACTIVE = BORDER_INACTIVE or "rgba(676767ff)"
GLOW_COLOR      = GLOW_COLOR      or BORDER_ACTIVE

-- Prefix of the programs the binds start: through uwsm when it's installed
-- (decided when it runs: Hyprland's Lua can't run commands). Set
-- LAUNCH = "uwsm app -- " (or "") in user/variables.lua to skip the check.
LAUNCH = LAUNCH or [[sh -c 'if command -v uwsm >/dev/null; then exec uwsm app -- "$@"; else exec "$@"; fi' sh ]]
