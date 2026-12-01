import QtQuick
import qs.theme

// How every panel OPENS (launcher, session menu, window switcher, OSD, polkit,
// and the menus — PopupMenu, a bit faster):
// "target" fades in while growing from Theme.anim.enterScale to full size, and
// the optional "backdrop" (the dimmed screen behind it) fades in with it.
// The values live in Theme.anim; change them there and every panel follows.
// (Closing has no animation here: the window goes away and Hyprland fades it out.)
//
//   Window that only exists while open (LazyLoader) — plays when created:
//       PanelEnter { target: panel; backdrop: dim; running: true }
//   Window that stays and is shown/hidden — play it on each show:
//       PanelEnter { id: opening; target: card }
//       onVisibleChanged: if (visible) opening.restart()
ParallelAnimation {
    id: root

    property Item target: null
    property Item backdrop: null
    property int duration: Theme.anim.enter

    // Starting state set right away, so the first frame never shows the
    // panel at full size/opacity before the animation kicks in.
    Component.onCompleted: {
        if (target) { target.opacity = 0; target.scale = Theme.anim.enterScale; }
        if (backdrop) backdrop.opacity = 0;
    }

    Anim { target: root.target; property: "opacity"; from: 0; to: 1; duration: root.duration }
    Anim { target: root.target; property: "scale"; from: Theme.anim.enterScale; to: 1; duration: root.duration }
    Anim { target: root.backdrop; property: "opacity"; from: 0; to: 1; duration: root.duration }
}
