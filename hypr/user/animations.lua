-- Your animations (https://wiki.hypr.land/Configuring/Advanced-and-Cool/Animations/),
-- starting from LegShell's. The shell follows the "global" one: its bezier and
-- speed are its own animation curve and closing speed (shell/theme/Theme.qml
-- asks Hyprland: hyprctl animations): keep a bezier on it.

-- Curves
hl.curve("prnBezier", {
    type = "bezier",
    points = {
        {0.55, 0},
        {0.45, 1}
    }
})
hl.curve("prnCurve", {
    type = "spring",
    mass = 1,
    stiffness = 100,
    dampening = 10
})

-- Animations
local bezierCurve = "prnBezier"

hl.animation({
    leaf = "global",
    enabled = true,
    speed = 3,
    bezier = bezierCurve,
    spring = "prnCurve"
})

local animations = {
    { "windows", 2, "popin 80%" },
    { "workspaces", 4, "slidefade 30%"},
    { "specialWorkspaceIn", 2, "slidefade top 50%"},
    { "specialWorkspaceOut", 2, "slidefade bottom 50%"},
}
for _, a in ipairs(animations) do
    hl.animation({
        leaf = a[1],
        enabled = true,
        speed = a[2],
        bezier = bezierCurve,
        style = a[3]
    })
end

