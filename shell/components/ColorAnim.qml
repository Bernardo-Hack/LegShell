import QtQuick
import qs.theme

// ColorAnimation with the shell's defaults: fast duration (hover feedback)
// and the speed curve from Hyprland's animations.lua (Theme.anim.curve).
//     Behavior on color { ColorAnim {} }
//     Behavior on color { ColorAnim { ms: Theme.anim.normal } }   (slower)
//
// While the theme's colors fade (Theme.colorsFading) it follows them at once:
// restarted on every frame of that fade, an in-out curve would barely move
// and then jump when the fade ends.
ColorAnimation {
    property int ms: Theme.anim.fast
    duration: Theme.colorsFading ? 0 : ms
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Theme.anim.curve
}
