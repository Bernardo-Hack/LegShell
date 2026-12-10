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
local function digitCode(d)
    return "code:" .. (d == 0 and 19 or (9 + d))
end

local function zoomfunction(value)
    local zoomvalue = hl.get_config("cursor:zoom_factor")
    if (zoomvalue + value) > 5.0 then
        hl.config({ cursor = { zoom_factor = 3.0 } })
    elseif (zoomvalue + value) < 1.0 then
        hl.config({ cursor = { zoom_factor = 1.0 } })
    else
        hl.config({ cursor = { zoom_factor = zoomvalue + value } })
    end
end

-------------------
---- MONITORS ----
-------------------

-- Move window between monitors
hl.bind(mainMod .. " + SHIFT + " .. digitCode(1), hl.dsp.window.move({ monitor = MONITOR1 }))
hl.bind(mainMod .. " + SHIFT + " .. digitCode(2), hl.dsp.window.move({ monitor = MONITOR2 }))

-- Focus on monitors
hl.bind(mainMod .. " + " .. digitCode(1), hl.dsp.focus({ monitor = MONITOR1 }))
hl.bind(mainMod .. " + " .. digitCode(2), hl.dsp.focus({ monitor = MONITOR2 }))

---------------------------
---- WINDOW MANAGEMENT ----
---------------------------

-- Window manipulation
hl.bind(mainMod .. " + Escape",      hl.dsp.exec_cmd("hyprctl kill"))
hl.bind(mainMod .. " + Q",           hl.dsp.window.close())
hl.bind(mainMod .. " + ALT + Space", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + F",           hl.dsp.window.fullscreen({ mode = 1 }))
hl.bind(mainMod .. " + J",           hl.dsp.layout("togglesplit"))

-- Change focus
hl.bind(mainMod .. " + Right", hl.dsp.focus({ direction = "r" }))
hl.bind(mainMod .. " + Left",  hl.dsp.focus({ direction = "l" }))
hl.bind(mainMod .. " + Up",    hl.dsp.focus({ direction = "u" }))
hl.bind(mainMod .. " + Down",  hl.dsp.focus({ direction = "d" }))

hl.bind(mainMod .. " + mouse_up",         hl.dsp.focus({ direction = "r" }))
hl.bind(mainMod .. " + mouse_down",       hl.dsp.focus({ direction = "l" }))
hl.bind(mainMod .. " + ALT + mouse_up",   hl.dsp.focus({ direction = "u" }))
hl.bind(mainMod .. " + ALT + mouse_down", hl.dsp.focus({ direction = "d" }))

-- Switch windows
hl.bind("ALT + Tab", hl.dsp.window.cycle_next())

-- Move active window around
hl.bind(mainMod .. " + SHIFT + Up",    hl.dsp.window.move({ direction = "u" }))
hl.bind(mainMod .. " + SHIFT + Right", hl.dsp.window.move({ direction = "r" }))
hl.bind(mainMod .. " + SHIFT + Left",  hl.dsp.window.move({ direction = "l" }))
hl.bind(mainMod .. " + SHIFT + Down",  hl.dsp.window.move({ direction = "d" }))

hl.bind(mainMod .. " + SHIFT + mouse_up",   hl.dsp.window.move({ direction = "r" }))
hl.bind(mainMod .. " + SHIFT + mouse_down", hl.dsp.window.move({ direction = "l" }))

-- Move window between workspaces
hl.bind(mainMod .. " + CONTROL + SHIFT + Right",      hl.dsp.window.move({ workspace = "m+1" }))
hl.bind(mainMod .. " + CONTROL + SHIFT + Left",       hl.dsp.window.move({ workspace = "m-1" }))
hl.bind(mainMod .. " + CONTROL + SHIFT + mouse_up",   hl.dsp.window.move({ workspace = "m+1" }))
hl.bind(mainMod .. " + CONTROL + SHIFT + mouse_down", hl.dsp.window.move({ workspace = "m-1" }))

-- Move & Resize with mouse
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag())
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize())

--------------------
---- WORKSPACES ----
--------------------

-- Move to adjacent workspaces and next empty on a given monitor
hl.bind(mainMod .. " + CONTROL + Right",      hl.dsp.focus({ workspace = "m+1" }))
hl.bind(mainMod .. " + CONTROL + Left",       hl.dsp.focus({ workspace = "m-1" }))
hl.bind(mainMod .. " + CONTROL + mouse_up",   hl.dsp.focus({ workspace = "m+1" }))
hl.bind(mainMod .. " + CONTROL + mouse_down", hl.dsp.focus({ workspace = "m-1" }))
hl.bind(mainMod .. " + CONTROL + Down",       hl.dsp.focus({ workspace = "emptym" }))

-- Special workspace (scratchpad)
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:scratch" }))
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("scratch"))

--------------
---- APPS ----
--------------

-- App Binds (the apps: user/variables.lua)
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(LAUNCH .. TERMINAL))
hl.bind(mainMod .. " + E",      hl.dsp.exec_cmd(LAUNCH .. FILE_MANAGER))
hl.bind(mainMod .. " + T",      hl.dsp.exec_cmd(LAUNCH .. EDITOR))
hl.bind(mainMod .. " + W",      hl.dsp.exec_cmd(LAUNCH .. BROWSER))

-------------------
---- UTILITIES ----
-------------------

-- Color picker
hl.bind(mainMod .. " + P", hl.dsp.exec_cmd("hyprpicker -a -n"))

-- Zoom
hl.bind(mainMod .. " + CONTROL + ALT + mouse_up ",   function() zoomfunction(1.5) end, { repeating = false })
hl.bind(mainMod .. " + CONTROL + ALT + mouse_down ", function() zoomfunction(-1.5) end, { repeating = false })
