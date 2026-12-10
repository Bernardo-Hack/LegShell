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
    },
    dwindle = {
        preserve_split = true,
        precise_mouse_move = true,
    }
})
