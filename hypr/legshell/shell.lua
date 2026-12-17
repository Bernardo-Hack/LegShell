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

-- Shell: screenshot, window switcher, session, lock
local generalBinds = {
    {"Print",                     "screenshot region"}, -- Opens screenshot manager
    {mainMod .. " + Tab",         "windows next"}, -- Switch to next window
    {mainMod .. " + SHIFT + Tab", "windows previous"}, -- Switch to previous window
    {mainMod .. " + ALT + C",     "session toggle"}, -- Opens session control
    {mainMod .. " + L",           "lock lock"}, -- Locks the session
}
for _, g in ipairs(generalBinds) do
    hl.bind(g[1],  hl.dsp.exec_cmd(qsCall .. g[2]))
end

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

-- Audio and Brightness
local soundBinds = {
    {"XF86AudioRaiseVolume",  "volume up"},
    {"XF86AudioLowerVolume",  "volume down"},
    {"XF86MonBrightnessUp",   "brightness up"},
    {"XF86MonBrightnessDown", "brightness down"},
}
for _, b in ipairs(soundBinds) do
    hl.bind(b[1],
        hl.dsp.exec_cmd(qsCall .. b[2]),
        {
            locked = true,
            repeating = true
        }
    )
end

-- Media and Mic/Audio mute
local mediaBinds = {
    { "XF86AudioPlay",    "media toggle" },
    { "XF86AudioPause",   "media toggle" },
    { "XF86AudioNext",    "media next" },
    { "XF86AudioPrev",    "media previous" },
    { "XF86AudioMute",    "volume toggleMute" },
    { "XF86AudioMicMute", "mic toggleMute" },
}
for _, m in ipairs(mediaBinds) do
    hl.bind(m[1],
        hl.dsp.exec_cmd(qsCall .. m[2]),
        {
            locked = true
        }
    )
end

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
-- launcher's 15% dim behind it stays unblurred (shell/panels/AppLauncher.qml).
-- Kept in a global: the shell turns it off and on live (Settings → Appearance
-- → Blur) with legshell_blur:set_enabled(...) (shell/services/WindowLook.qml)
legshell_blur = hl.layer_rule({
    name = "legshell",
    match = {
        namespace = "^(quickshell|qs-(launcher|session|osd|notifications|dock|polkit|switcher))$",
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
