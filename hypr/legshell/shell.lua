-- Everything the shell needs from Hyprland: its keys (launcher, its tabs and
-- the "qs-launcher" submap, window switcher, print, lock, session menu,
-- volume/media/brightness, Caps/Num Lock), the lock screen's settings, the blur
-- behind its panels and the screenshot editor's rule. Loaded by the full config
-- (hyprland.lua) AND by an existing config that only integrates LegShell
-- (legshell/integrate.lua): keep it free of everything else — the look, the
-- other binds and rules are the user's (user/*.lua).
-- The launcher's "Atalhos" section lists this file too (keep the "-- comment"
-- above each group).

------------------
---- LegShell ----
------------------

local mainMod = "SUPER"
local launcherBind = mainMod .. " + Space"
local qsCall = "qs -c legshell ipc call "

---------------
---- Binds ----
---------------

-- Switch windows (around the cursor)
hl.bind(
    mainMod .. " + Tab",
    hl.dsp.exec_cmd(
        qsCall .. "windows next"
    )
)
hl.bind(
    mainMod .. " + SHIFT + Tab",
    hl.dsp.exec_cmd(
        qsCall .. "windows previous"
    )
)

-- Screen Capture
hl.bind(
    "Print",
    hl.dsp.exec_cmd(
        qsCall .. "screenshot region"
    )
)

-- Session
hl.bind(
    mainMod .. " + ALT + C",
    hl.dsp.exec_cmd(
        qsCall .. "session toggle"
    )
)
hl.bind(
    mainMod .. " + L",
    hl.dsp.exec_cmd(
    qsCall .. "lock lock"
    )
)

-- LegShell launcher: Super+Space opens it on the All tab and, with it open,
-- closes it from any tab. The other keys are one per tab: they open the
-- launcher on that tab; with it open, switch to the tab — or close it if it's
-- already there. All of them are also bound inside the "qs-launcher" submap
-- (below). The launcher shows these same keys on its tabs (Provider "shortcut"
-- in shell/launcher/providers): keep both equal.
local launcherToggle = qsCall .. "launcher toggle"
local launcherTabs = {
    { mainMod .. " + D",      "apps" },
    { mainMod .. " + V",      "clipboard" },
    { mainMod .. " + period", "emoji" },
    { mainMod .. " + N",      "notifications" },
    { mainMod .. " + X",      "hardware" },
    { mainMod .. " + Z",      "settings" },
    { mainMod .. " + A",      "media" },
}
hl.bind(launcherBind, hl.dsp.exec_cmd(launcherToggle))
for _, tab in ipairs(launcherTabs) do
    hl.bind(tab[1], hl.dsp.exec_cmd(qsCall .. "launcher toggleSection " .. tab[2]))
end

-- While the launcher is open, the shell puts Hyprland in this submap: only the
-- tabs' keys work, so the rest of the keyboard reaches the launcher instead of
-- becoming Hyprland shortcuts. Closing it goes back to normal. The name
-- "qs-launcher" is what shell/services/Launcher.qml switches to: keep it.
-- Super+Esc = emergency exit, if the shell hangs with the launcher open.
hl.define_submap("qs-launcher", function()
    hl.bind(mainMod .. " + Escape", hl.dsp.submap("reset"))
    hl.bind(launcherBind, hl.dsp.exec_cmd(launcherToggle))
    for _, tab in ipairs(launcherTabs) do
        hl.bind(tab[1], hl.dsp.exec_cmd(qsCall .. "launcher toggleSection " .. tab[2]))
    end
    hl.bind("Print", hl.dsp.exec_cmd(qsCall .. "screenshot region"))
end)

---------------------------
---- Hardware Controls ----
---------------------------

-- Audio
hl.bind("XF86AudioRaiseVolume", 
    hl.dsp.exec_cmd(qsCall .. "volume up"),
    { locked = true, repeating = true }
)
hl.bind("XF86AudioLowerVolume", 
    hl.dsp.exec_cmd(qsCall .. "volume down"),
    { locked = true, repeating = true }
)
hl.bind("XF86AudioMute",        
    hl.dsp.exec_cmd(qsCall .. "volume toggleMute"),
    { locked = true }
)
hl.bind("XF86AudioMicMute",     
    hl.dsp.exec_cmd(qsCall .. "mic toggleMute"),
    { locked = true }
)

-- Media
hl.bind("XF86AudioPlay",
    hl.dsp.exec_cmd(qsCall .. "media toggle"),
    { locked = true }
)
hl.bind("XF86AudioPause",
    hl.dsp.exec_cmd(qsCall .. "media toggle"),
    { locked = true }
)
hl.bind("XF86AudioNext",
    hl.dsp.exec_cmd(qsCall .. "media next"),
    { locked = true }
)
hl.bind("XF86AudioPrev",
    hl.dsp.exec_cmd(qsCall .. "media previous"),
    { locked = true }
)

-- Brightness
hl.bind("XF86MonBrightnessUp",
    hl.dsp.exec_cmd(qsCall .. "brightness up"),
    { locked = true, repeating = true }
)
hl.bind("XF86MonBrightnessDown",
    hl.dsp.exec_cmd(qsCall .. "brightness down"),
    { locked = true, repeating = true }
)

-- Caps / Num Lock: the key still goes to the apps (non_consuming); this only
-- tells the shell to read the LEDs now (its Caps Lock OSD and warnings)
local lockKeyOpts = {
    locked = true,
    non_consuming = true,
    ignore_mods = true,
    submap_universal = true
}
hl.bind("Caps_Lock", hl.dsp.exec_cmd(qsCall .. "keyboard refresh"), lockKeyOpts)
hl.bind("Num_Lock",  hl.dsp.exec_cmd(qsCall .. "keyboard refresh"), lockKeyOpts)

---------------------------
---- Shell Layer Rules ----
---------------------------

-- LegShell's panels: blur behind the see-through ones. ignore_alpha: the
-- launcher's 15% dim behind it stays unblurred (shell/panels/AppLauncher.qml)
hl.layer_rule({
    name = "legshell",
    match = {
        namespace = "^(quickshell|qs-(launcher|session|osd|notifications))$",
    },
    ignore_alpha = 0.28,
    blur = true,
    blur_popups = true,
})

-- The lock screen: Hyprland keeps drawing the desktop under it, so it fades in
-- over the desktop and out revealing it (while locked it is opaque: nothing
-- behind it shows). And if the shell crashes while locked, restarting it from a
-- TTY (systemctl --user restart legshell) takes the lock over again.
hl.config({
    misc = {
        session_lock_xray = true,
        allow_session_lock_restore = true,
    },
})

-- The screenshot editor (Print → edit) floats
hl.window_rule({
    match = {
        class = "^(.*swash)$",
        title = "^(Swash)$"
    },
    min_size = {
        "max(monitor_w, monitor_h)*0.35",
        "min(monitor_w, monitor_h)*0.35"
    },
    float = true
})
