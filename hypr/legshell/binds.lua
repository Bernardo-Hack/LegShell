-- LegShell keybinds. Add yours (or replace these) in user/binds.lua.
-- The launcher's "Atalhos" section lists this file and user/binds.lua
-- (shell/launcher/Binds.js reads them: keep the "-- comment" above each group).

local mainMod = "SUPER"
local launcherBind = mainMod .. " + Space"
local qsCall = "qs -c legshell ipc call "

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
hl.bind("ALT + Tab",                 hl.dsp.window.cycle_next())
hl.bind(mainMod .. " + Tab",         hl.dsp.exec_cmd(qsCall .. "windows next"))
hl.bind(mainMod .. " + SHIFT + Tab", hl.dsp.exec_cmd(qsCall .. "windows previous"))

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

--------------------------------
---- LAUNCHER AND UTILITIES ----
--------------------------------

-- App Binds (the apps: user/variables.lua)
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(LAUNCH .. TERMINAL))
hl.bind(mainMod .. " + E",      hl.dsp.exec_cmd(LAUNCH .. FILE_MANAGER))
hl.bind(mainMod .. " + T",      hl.dsp.exec_cmd(LAUNCH .. EDITOR))
hl.bind(mainMod .. " + C",      hl.dsp.exec_cmd(LAUNCH .. CALCULATOR))
hl.bind(mainMod .. " + W",      hl.dsp.exec_cmd(LAUNCH .. BROWSER))

-- Screen Capture
hl.bind("Print", hl.dsp.exec_cmd(qsCall .. "screenshot region"))

-- Session
hl.bind(mainMod .. " + L",       hl.dsp.exec_cmd(qsCall .. "lock lock"))
hl.bind(mainMod .. " + ALT + C", hl.dsp.exec_cmd(qsCall .. "session toggle"))

-- LegShell launcher: one key per tab. Opens the launcher on that tab; with it
-- open, switches to the tab — or closes it if it's already there. Also bound
-- inside the "qs-launcher" submap (below). The launcher shows these same keys
-- on its tabs (Provider "shortcut" in shell/launcher/providers): keep both equal.
local launcherTabs = {
    { launcherBind,           "all" },
    { mainMod .. " + D",      "apps" },
    { mainMod .. " + V",      "clipboard" },
    { mainMod .. " + period", "emoji" },
    { mainMod .. " + N",      "notifications" },
    { mainMod .. " + X",      "hardware" },
    { mainMod .. " + Z",      "settings" },
    { mainMod .. " + A",      "media" },
}
for _, tab in ipairs(launcherTabs) do
    hl.bind(tab[1], hl.dsp.exec_cmd(qsCall .. "launcher toggleSection " .. tab[2]))
end

-- While the launcher is open, the shell puts Hyprland in this submap: only the
-- tabs' keys work, so the rest of the keyboard reaches the launcher instead of
-- becoming Hyprland shortcuts. Closing it goes back to normal.
-- Super+Esc = emergency exit, if the shell hangs with the launcher open.
hl.define_submap("qs-launcher", function()
    hl.bind(mainMod .. " + Escape", hl.dsp.submap("reset"))
    for _, tab in ipairs(launcherTabs) do
        hl.bind(tab[1], hl.dsp.exec_cmd(qsCall .. "launcher toggleSection " .. tab[2]))
    end
    hl.bind("Print", hl.dsp.exec_cmd(qsCall .. "screenshot region"))
end)

---------------------------
---- HARDWARE CONTROLS ----
---------------------------

-- Audio
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(qsCall .. "volume up"),   { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(qsCall .. "volume down"), { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd(qsCall .. "volume toggleMute"), { locked = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd(qsCall .. "mic toggleMute"),    { locked = true })

-- Media
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd(qsCall .. "media toggle"),   { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd(qsCall .. "media toggle"),   { locked = true })
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd(qsCall .. "media next"),     { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd(qsCall .. "media previous"), { locked = true })

-- Brightness
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(qsCall .. "brightness up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(qsCall .. "brightness down"), { locked = true, repeating = true })

-- Caps / Num Lock: the key still goes to the apps (non_consuming); this only
-- tells the shell to read the LEDs now (its Caps Lock OSD and warnings)
local lockKeyOpts = { locked = true, non_consuming = true, ignore_mods = true, submap_universal = true }
hl.bind("Caps_Lock", hl.dsp.exec_cmd(qsCall .. "keyboard refresh"), lockKeyOpts)
hl.bind("Num_Lock",  hl.dsp.exec_cmd(qsCall .. "keyboard refresh"), lockKeyOpts)
