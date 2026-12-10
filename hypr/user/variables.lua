-- Your variables. Loaded first: your other files (binds, rules, workspaces...)
-- use them, and the login screen copies this file too.

-- Apps for Super+Return / E / T / W (user/binds.lua)
TERMINAL     = "kitty"
FILE_MANAGER = "dolphin"
BROWSER      = "firefox"
EDITOR       = "vscodium"

-- Monitors, left to right (the ones connected when the config loads)
local function monitorsLeftToRight()
    local list = {}
    for _, m in ipairs(hl.get_monitors()) do
        list[#list + 1] = { name = m.name, x = m.x }
    end
    table.sort(list, function(a, b) return a.x < b.x end)
    local names = {}
    for i, m in ipairs(list) do names[i] = m.name end
    return names
end

local found = monitorsLeftToRight()
MONITOR1 = found[1] or "DP-1"        -- nothing found: these names
MONITOR2 = found[2] or MONITOR1      -- a single monitor: the same one
PRIMARY_MONITOR = MONITOR1

-- Window borders and glow (user/decorations.lua, user/misc.lua)
BORDER_ACTIVE   = "rgba(ffffff99)"
BORDER_INACTIVE = "rgba(676767ff)"
GLOW_COLOR      = BORDER_ACTIVE

-- Prefix of the programs your binds start: through uwsm when it's installed
-- (decided when it runs: Hyprland's Lua can't run commands). Use
-- LAUNCH = "uwsm app -- " (or "") to skip the check.
LAUNCH = [[sh -c 'if command -v uwsm >/dev/null; then exec uwsm app -- "$@"; else exec "$@"; fi' sh ]]
