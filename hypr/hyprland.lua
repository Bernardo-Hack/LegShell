-- LegShell — Hyprland config (Lua). ~/.config/hypr/hyprland.lua is a link to
-- this file (install.sh). It loads, in this order:
--   user/variables     your apps, monitors and colors (the defaults use them)
--   legshell/*         LegShell's defaults: updated with LegShell, don't edit
--                      them — override in user/ instead
--   user/*             yours, created once by the installer from the models in
--                      the repo's hypr/user/ and never overwritten. They load
--                      last, so they can change anything set before them.
-- A user/ file that doesn't exist is just skipped.

local function mine(name)
    local ok, err = pcall(require, "user." .. name)
    if not ok and not tostring(err):find("module 'user." .. name .. "' not found", 1, true) then
        error(err, 0)   -- it exists, but has an error: show it
    end
end

mine("variables")
for _, name in ipairs({ "variables", "animations", "decorations", "misc", "rules", "binds", "shell", "autostart" }) do
    require("legshell." .. name)
end
for _, name in ipairs({ "monitors", "inputs", "layouts", "workspaces", "rules", "binds", "autostart", "overrides" }) do
    mine(name)
end
