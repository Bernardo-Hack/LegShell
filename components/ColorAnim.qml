import QtQuick
import qs.theme

// ColorAnimation with the shell's defaults: fast duration (hover feedback)
// and the speed curve from Hyprland's animations.lua (Theme.anim.curve).
//     Behavior on color { ColorAnim {} }
ColorAnimation {
    duration: Theme.anim.fast
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Theme.anim.curve
}
