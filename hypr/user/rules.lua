-- Your window rules (https://wiki.hypr.land/Configuring/Basics/Window-Rules/)
-- They load after legshell/rules.lua.
-- Parts of these rules come from CachyOS's Hyprland config
-- (cachyos-hypr-noctalia, GPL-1.0-only as declared by its package)
-- see THIRD-PARTY.md.

-------------------------
---- Games and Steam ----
-------------------------

local gamingApps = "^(steam_app.*|gamescope)$"
local gamingWorkspace = "name:gaming"

-- Games: their own workspace, never fullscreen
local gameWindows = {
    { class = gamingApps },
    { content = "game" },
    { xdg_tag = "^(.*game.*)$" },
    { class = "^(steam)$", title = "^(Launching\\.{3})$" },
}
for _, g in ipairs(gameWindows) do
    hl.window_rule({
        match = g,
        workspace = gamingWorkspace,
        suppress_event = "fullscreen"
    })
end

-- Steam floating windows
local steamFloatTitles = { "^(Friends List)$", "^(Launching\\.{3})$" }
for _, title in ipairs(steamFloatTitles) do
    hl.window_rule({
        match = { class = "^(steam)$", title = title },
        float = true,
        center = true,
    })
end

-- Steam's untitled game windows float centered
hl.window_rule({
    match = {
        class         = "^(steam_app.*)$",
        initial_title = "^$",
    },
    center           = true,
    float            = true,
})

--------------
---- Apps ----
--------------

-- Exe
hl.window_rule({
    match = {
        class = "^(.*\\.exe)$",
        float = true
    },
    monitor = PRIMARY_MONITOR,
    center = true,
    fullscreen_state = 0
})

-- Launchers
hl.window_rule({
    match = {
        class = "^(.*[Ll]auncher.*)$"
    },
    float = true,
    monitor = PRIMARY_MONITOR
})

-- Ark
hl.window_rule({
    match = {
        class = "^(org\\.kde\\.ark)$"
    },
    float = true,
    size = {
        "max(monitor_w, monitor_h)*0.40",
        "min(monitor_w, monitor_h)*0.40"
    }
})

-- Dolphin
local dolphinDialogs = "^(Moving.*|Create New.*|Extract.*|Compress.*|Copying.*|Progress.*|Configure.*|Properties.*|Choose\\sApplication.*)$"
hl.window_rule({
    match = {
        class = "^(org\\.kde\\.dolphin)$",
        title = "negative:" .. dolphinDialogs,
    },
    float = true,
    size = {
        "max(monitor_w, monitor_h)*0.65",
        "min(monitor_w, monitor_h)*0.65"
    },
})

-- KeepSecret
hl.window_rule({
    match = {
        title = "^([Kk]eep[Ss]ecret)$"
    },
    float = true,
    size = {
        "max(monitor_w, monitor_h)*0.65",
        "min(monitor_w, monitor_h)*0.65"
    },
})
