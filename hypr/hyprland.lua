-- LegShell — Hyprland config (Lua). ~/.config/hypr/hyprland.lua is a link to
-- this file (install.sh). It loads, in this order:
--   user/variables     your apps, monitors and colors (your other files use them)
--   legshell/shell     what the shell needs: its keys, the launcher submap, the
--                      lock screen's settings, the blur behind its panels.
--                      Updated with LegShell: don't edit it — override in user/
--   legshell/rules     general window rules (dialogs, utility windows,
--                      Picture-in-Picture, opacity). Updated with LegShell too
--   legshell/autostart the session environment for systemd
--   user/*             yours: monitors, input, look, animations, rules, binds...
--                      Created once by the installer from the models in the
--                      repo's hypr/user/ (LegShell's look and binds) and never
--                      overwritten. They load last, so they can change anything.
-- A user/ file that doesn't exist is just skipped.

local function mine(name)
    local ok, err = pcall(require, "user." .. name)
    if not ok and not tostring(err):find("module 'user." .. name .. "' not found", 1, true) then
        error(err, 0)   -- it exists, but has an error: show it
    end
end

mine("variables")
require("legshell.shell")
require("legshell.rules")
require("legshell.autostart")

local userFiles = {
    "monitors", "inputs",
    "layouts", "workspaces",
    "animations", "decorations",
    "misc", "rules",
    "binds", "autostart"
}
for _, name in ipairs(userFiles) do
    mine(name)
end
