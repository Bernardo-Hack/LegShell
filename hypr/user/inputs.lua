-- Your keyboard, mouse and touchpad (https://wiki.hypr.land/Configuring/Variables/#input).

hl.config({
    input = {
        kb_layout = "us",   -- install.sh writes your system's layout here (localectl)
        -- kb_variant = "",
        -- sensitivity = 0,          -- -1.0 … 1.0 (depends on your mouse)
        accel_profile = "flat",
        touchpad = { natural_scroll = true },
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
