-- Your look, starting from LegShell's: gaps, borders, rounding, opacity, blur,
-- shadow, glow. Colors from user/variables.lua (BORDER_ACTIVE, BORDER_INACTIVE,
-- GLOW_COLOR). decoration.blur is also how strong the blur behind the shell's
-- see-through panels is.
-- The shell gives the windows its own shadow, the theme's colors on the
-- border and glow and its rounded corners, over the ones here (hyprland.lua:
-- legshell_window_shadow, legshell_window_border, legshell_window_rounding).
-- Set one to false here to keep yours, e.g.
--   legshell_window_rounding = false

hl.config({
    general = {
        gaps_in = 3,
        gaps_out = 5,
        border_size = 1,
        no_focus_fallback = true,
        col = {
            active_border = BORDER_ACTIVE,
            inactive_border = BORDER_INACTIVE,
        },
        snap = {
            enabled = true,
            respect_gaps = true,
            monitor_gap = 5,
            window_gap = 5,
        },
    },
    decoration = {
        rounding = 5,
        rounding_power = 1.5,
        active_opacity = 0.95,
        inactive_opacity = 0.75,
        dim_special = 0.3,
        dim_inactive = true,
        dim_strength = 0.1,
        fullscreen_opacity = 1,
        blur = {
            new_optimizations = true,
            size = 6,
            passes = 2,
            special = true,
            popups = false,
        },
        shadow = {
            enabled = true,
            range = 20,
            render_power = 4,
        },
        glow = {
            enabled = true,
            color = GLOW_COLOR,
            color_inactive = BORDER_INACTIVE,
            range = 5,
            render_power = 4,
        },
        motion_blur = {
            enabled = false,
        },
        wobble = {
            enabled = true,
            mesh = 2,
            stiffness = 500,
            damping = 50,
            mass = 0.75,
            intensity = 0.5,
        },
    },
})
