import QtQuick
import qs.theme

// NumberAnimation with the shell's defaults: normal duration and the speed
// curve from Hyprland's animations.lua (Theme.anim.curve).
// Use it anywhere you'd use NumberAnimation:
//     Behavior on x { Anim {} }
//     Anim on opacity { to: 1 }
//     Anim { target: panel; property: "scale"; to: 1; duration: Theme.anim.fast }
NumberAnimation {
    duration: Theme.anim.normal
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Theme.anim.curve
}
