-- Your layouts' settings (https://wiki.hypr.land/Configuring/Layouts/).
-- workspaces.lua picks which layout each workspace uses.

hl.config({
    master = {
        orientation = "center",
        slave_count_for_center_master = 4,
        center_master_fallback = "right",
        mfact = 0.65,
    },
    scrolling = {
        direction = "right",
        focus_fit_method = 0,
        column_width = 0.65,
        -- 2: a click only brings a column into view when at least
        -- follow_min_visible (40%) of it shows (keybinds always do). Stops a
        -- click on a side bar, lying over a half-hidden column, from centering it
        follow_focus = 2,
    },
    dwindle = {
        preserve_split = true,
        precise_mouse_move = true,
    }
})
