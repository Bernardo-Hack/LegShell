-- Your keybinds, starting from LegShell's: windows, workspaces, apps. The
-- shell's own keys (launcher, print, lock, volume...) are in legshell/shell.lua,
-- loaded before this file: binding one of those keys here replaces it. The
-- launcher's Shortcuts section lists this file (keep a "-- comment" above each
-- group: it names the group).

-- Some of these binds come from CachyOS's Hyprland config (cachyos-hypr-noctalia,
-- GPL-1.0-only as declared by its package): see THIRD-PARTY.md.

local mainMod = "SUPER"

-- AZERTY fix: the number-row keys emit symbols (& é " ' ...) without Shift, so
-- binding to the digit characters fails. Bind by physical keycode instead.
-- Digit d -> evdev keycode: 1..9 => 10..18, 0 => 19

-- Uncomment it and use it in a bind, e.g.:
--   hl.bind(mainMod .. " + " .. digitCode(1), hl.dsp.focus({ monitor = MONITOR1 }))

-- local function digitCode(d)
--     return "code:" .. (d == 0 and 19 or (9 + d))
-- end

local function zoomfunction(value)
    local zoomvalue = hl.get_config("cursor:zoom_factor")
    if (zoomvalue + value) > 5.0 then
        hl.config({ cursor = { zoom_factor = 5.0 } })
    elseif (zoomvalue + value) < 1.0 then
        hl.config({ cursor = { zoom_factor = 1.0 } })
    else
        hl.config({ cursor = { zoom_factor = zoomvalue + value } })
    end
end

--------------------
---- Move Focus ----
--------------------

-- Change focus
local changeWindowFocusBinds = {
    { " + Right",            "r"},
    { " + Left",             "l"},
    { " + Up",               "u"},
    { " + Down",             "d"},
    { " + mouse_up",         "r"},
    { " + mouse_down",       "l"},
    { " + ALT + mouse_up",   "u"},
    { " + ALT + mouse_down", "d"},
}
for _, f in ipairs(changeWindowFocusBinds) do
    hl.bind( mainMod .. f[1], hl.dsp.focus({ direction = f[2] }))
end

-- Change workspace focus
local workspaceFocusBinds = {
    { " + CONTROL + Right",      "m+1"},
    { " + CONTROL + Left",       "m-1"},
    { " + CONTROL + mouse_up",   "m+1"},
    { " + CONTROL + mouse_down", "m-1"},
}
for _, f in ipairs(workspaceFocusBinds) do
    hl.bind( mainMod .. f[1], hl.dsp.focus({ workspace = f[2] }))
end

----------------------------
---- Windows Management ----
----------------------------

-- Window manipulation
hl.bind(mainMod .. " + Escape",      hl.dsp.exec_cmd("hyprctl kill"))
hl.bind(mainMod .. " + Q",           hl.dsp.window.close())
hl.bind(mainMod .. " + ALT + Space", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + F",           hl.dsp.window.fullscreen({ mode = 1 }))
hl.bind(mainMod .. " + J",           hl.dsp.layout("togglesplit"))

-- Move & Resize with mouse
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag())
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize())

-- Move active window
local moveWindowBinds = {
    { " + SHIFT + Up",               "u"},
    { " + SHIFT + Right",            "r"},
    { " + SHIFT + Left",             "l"},
    { " + SHIFT + Down",             "d"},
    { " + SHIFT + mouse_up",         "r"},
    { " + SHIFT + mouse_down",       "l"},
    { " + ALT + SHIFT + mouse_up",   "u"},
    { " + ALT + SHIFT + mouse_down", "d"},
}
for _, m in ipairs(moveWindowBinds) do
    hl.bind( mainMod .. m[1], hl.dsp.window.move({ direction = m[2] }))
end

-- Moves window between workspaces
local moveWindowWorkspacesBinds = {
    { " + CONTROL + SHIFT + Right",      "m+1"},
    { " + CONTROL + SHIFT + Left",       "m-1"},
    { " + CONTROL + SHIFT + mouse_up",   "m+1"},
    { " + CONTROL + SHIFT + mouse_down", "m-1"},
}
for _, m in ipairs(moveWindowWorkspacesBinds) do
    hl.bind( mainMod .. m[1], hl.dsp.window.move({ workspace = m[2] }))
end

--------------------
---- Workspaces ----
--------------------

-- Move to empty workspace
hl.bind(mainMod .. " + CONTROL + Down", hl.dsp.focus({ workspace = "emptym" }))

-- Special workspace (scratchpad)
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:scratch" }))
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("scratch"))

--------------
---- Apps ----
--------------

-- App Binds (the apps: user/variables.lua)
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(LAUNCH .. TERMINAL))
hl.bind(mainMod .. " + E",      hl.dsp.exec_cmd(LAUNCH .. FILE_MANAGER))
hl.bind(mainMod .. " + T",      hl.dsp.exec_cmd(LAUNCH .. EDITOR))
hl.bind(mainMod .. " + W",      hl.dsp.exec_cmd(LAUNCH .. BROWSER))

-------------------
---- Utilities ----
-------------------

-- Color picker
hl.bind(mainMod .. " + P", hl.dsp.exec_cmd("hyprpicker -a -n"))

-- Zoom
hl.bind(mainMod .. " + CONTROL + ALT + mouse_up",   function() zoomfunction(1.5) end, { repeating = false })
hl.bind(mainMod .. " + CONTROL + ALT + mouse_down", function() zoomfunction(-1.5) end, { repeating = false })
