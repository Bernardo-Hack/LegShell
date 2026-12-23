-- LegShell's general window rules
-- Updated with LegShell: don't edit it. To change one of these for an app,
-- give the same property another value in user/rules.lua (it loads later)

-- Most of these rules come from CachyOS's Hyprland config
-- (cachyos-hypr-noctalia, GPL-1.0-only as declared by its package)
-- see THIRD-PARTY.md.

-----------------
---- General ----
-----------------

-- Floating windows keep their size
hl.window_rule({
    match = {
        float = true
    },
    persistent_size = true
})

-- Picture-in-Picture: small, pinned, in a corner
hl.window_rule({
    match = {
        title = "^([Pp]icture[-\\s]?[Ii]n[-\\s]?[Pp]icture)(.*)$"
    },
    float = true,
    size = {
        "max(monitor_w, monitor_h)*0.17",
        "min(monitor_w, monitor_h)*0.17"
    },
    keep_aspect_ratio = true,
    pin               = true,
    opacity = "1.0 override"
})

-- Opacity: apps that look wrong see-through stay solid
local opacityOverrides = {
    { class = "^(kitty|com\\.mitchellh\\.ghostty|org\\.kde\\.konsole|Alacritty|org\\.gnome\\.Terminal|xfce[0-9]?-terminal|foot|org\\.wezfurlong\\.wezterm)$" },
    { class = "^(firefox|zen|[Bb]rave-browser.*|[Gg]oogle-chrome.*|[Oo]pera.*)$" },
    { class = "^(mpv|org\\.kde\\.haruna|.*plex.*|org\\.kde\\.gwenview|.*vlc.*)$" },
}
for _, o in ipairs(opacityOverrides) do
    hl.window_rule({
        match = o,
        opacity = "1.0 override"
    })
end

-- Utility windows float
local floatApps = {
    { class = "^(kvantummanager|qt[56]ct|nwg-look)$" },
    { class = "^(org\\.pulseaudio\\.pavucontrol|blueman-manager|nm-applet|nm-connection-editor)$" },
    { title = "^(Winetricks.*|Protontricks.*)$" },
    { class = "^(org\\.kde\\.keditfiletype)$" },
}
for _, m in ipairs(floatApps) do
    hl.window_rule({
        match = m,
        float = true
    })
end

-- Common dialogs float
local modalMatches = {
    { title = "^(Open|Authentication Required|Add Folder to Workspace|Choose Files|Save As|Confirm to replace files|File Operation Progress)$" },
    { initial_title = "^(Open File)$" },
    { class = "^([Xx]dg-desktop-portal-gtk)$" },
    { title = "^(File Upload|Choose wallpaper|Library)(.*)$" },
    { class = "^(.*dialog.*)$" },
    { title = "^(.*dialog.*)$" },
    { class = "^(hyprland-share-picker)$" },
}
for _, m in ipairs(modalMatches) do
    hl.window_rule({
        match = m,
        float = true
    })
end

-- Apps asking to maximize themselves: ignored
hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- XWayland drag-and-drop fix
hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})
