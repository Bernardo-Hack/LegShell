-- Your keyboard, mouse and touchpad (https://wiki.hypr.land/Configuring/Variables/#input).

hl.config({
    input = {
        kb_layout = "us",   -- install.sh writes your system's layout here (localectl)
        -- kb_variant = "",
        -- sensitivity = 0,          -- -1.0 … 1.0 (depends on your mouse)
        accel_profile = "flat",
        touchpad = {
            natural_scroll = true,
            -- scroll_factor = 0.67,  -- touchpad scroll speed (would be 33% slower)
        },
    },
    gestures = {
        workspace_swipe_cancel_ratio = 0.3, -- how far a swipe must go to switch workspace
        workspace_swipe_distance = 600, -- px of swipe for a whole workspace (default 300)
    },
    cursor = {
        -- no_hardware_cursors = 1,  -- software cursor: helps if the cursor looks wrong
        warp_on_toggle_special = 1,

        -- Super+Ctrl+Alt+wheel zoom (user/binds.lua)
        zoom_detached_camera = false,
        zoom_disable_aa = true,
        zoom_rigid = true,
    },
})

-- Four fingers sideways on the touchpad: previous / next workspace
hl.gesture({
    action = "workspace",
    fingers = 4,
    direction = "horizontal"
})

-- Four finger downwards on the touchpad: opens / closes special workspace
hl.gesture({
    action = "special",
    fingers = 4,
    direction = "down",
    workspace_name = "scratch"
})

-- Three fingers sideways on the touchpad: scrolls the windows (scrolling layout only)
hl.gesture({
    action = "scroll_move",
    fingers = 3,
    direction = "horizontal"
})

-- Three Finger pinch on the touchpad: incremental zoom
hl.gesture({
    action = "cursor_zoom",
    fingers = 3,
    direction = "pinch",
    zoom_level = 1,
    mode = "live"
})
