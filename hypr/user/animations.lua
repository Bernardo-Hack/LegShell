-- Your animations (https://wiki.hypr.land/Configuring/Advanced-and-Cool/Animations/),
-- starting from LegShell's. The shell follows the "global" one: its bezier and speed are its own animation
-- curve and closing speed (shell/theme/Theme.qml asks Hyprland: hyprctl animations):
-- keep a bezier on it.
-- The curves come from Hyprland's example config (the beziers) and CachyOS's
-- Hyprland config (overshoot and the springs): see THIRD-PARTY.md.

-- Default beziers
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })
hl.curve("overshoot",      { type = "bezier", points = { {0.5, 0.9}, {0.1, 1.1}     } })

-- Default springs
hl.curve("easy",           { type = "spring", mass = 1, stiffness = 500, dampening = 35 })
hl.curve("rubber",         { type = "spring", mass = 1, stiffness = 200,  dampening = 15 })

-- Custom curves
hl.curve("prnBezier",       { type = "bezier", points = { {0.5, 0}, {0.25, 1} } })
hl.curve("prnCurve",        { type = "spring", mass = 1, stiffness = 100,  dampening = 10 })

-- Animations
hl.animation({ leaf = "global",              enabled = true, speed = 3, bezier = "prnBezier", spring = "prnCurve" })
hl.animation({ leaf = "windows",             enabled = true, speed = 2, bezier = "prnBezier", style = "gnomed" })
hl.animation({ leaf = "workspaces",          enabled = true, speed = 4, bezier = "prnBezier", style = "slidefade 30%" })
hl.animation({ leaf = "specialWorkspaceIn",  enabled = true, speed = 2, bezier = "prnBezier", style = "slidefade top 50%" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 2, bezier = "prnBezier", style = "slidefade bottom 50%" })
