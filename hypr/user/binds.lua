-- Your keybinds, starting from LegShell's: windows, workspaces, apps. The
-- shell's own keys (launcher, print, lock, volume...) are in legshell/shell.lua,
-- loaded before this file: binding one of those keys here replaces it. The
-- launcher's Shortcuts section lists this file (keep a "-- comment" above each
-- group: it names the group).
-- Some of these binds come from CachyOS's Hyprland config (cachyos-hypr-noctalia,
-- GPL-1.0-only as declared by its package): see THIRD-PARTY.md.

local mainMod = "SUPER"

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
hl.bind(mainMod .. " + C",      hl.dsp.exec_cmd(LAUNCH .. CALCULATOR))
hl.bind(mainMod .. " + W",      hl.dsp.exec_cmd(LAUNCH .. BROWSER))

--------------
---- MINE ----
--------------

-- Color picker
-- hl.bind(mainMod .. " + P", hl.dsp.exec_cmd("hyprpicker -a -n"))
