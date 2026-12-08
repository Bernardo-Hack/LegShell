-- Your general settings, starting from LegShell's. (The lock screen's own
-- settings are in legshell/shell.lua.)
-- Some of these settings come from CachyOS's Hyprland config (cachyos-hypr-noctalia,
-- GPL-1.0-only as declared by its package): see THIRD-PARTY.md.

hl.config({
    ecosystem = {
        no_update_news = true,
        no_donation_nag = true,
    },
    misc = {
        col = {
            splash = BORDER_ACTIVE,
        },
        middle_click_paste = false,
        enable_swallow = true,
        swallow_regex = "(kitty|ghostty|[Kk]onsole|Alacritty|gnome-terminal|xfce[0-9]?-terminal)",
        vrr = 1,
    },
    render = {
        direct_scanout = 2,
        -- Use the option below if you find games constantly black screening for a couple seconds whenever direct scanout enables/disables
        -- non_shader_cm = 0,
    },
    xwayland = {
        force_zero_scaling = true,
        use_nearest_neighbor = true,
    },
})
