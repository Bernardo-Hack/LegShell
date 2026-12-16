import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.theme
import qs.components
import qs.services

// The OSD "pill", centered on the focused screen: at the top, middle or bottom
// (Preferences.osdPosition).
Scope {
    PanelWindow {
        id: window

        screen: Screens.focused

        // Exit like the launcher's: the window just goes away and Hyprland's
        // layer animation fades it out (blur included).
        visible: Osd.visible
        onVisibleChanged: if (visible) opening.restart()

        // Only "top"/"bottom" (or nothing): layer-shell centers it on the free axes.
        // Custom: top-left corner at { x, y }, kept inside this monitor.
        readonly property var custom: Preferences.osdPosition === "custom" ? Preferences.customPosition("osd") : null
        anchors.top: Preferences.osdPosition === "top" || custom !== null
        anchors.bottom: Preferences.osdPosition === "bottom" || (Preferences.osdPosition === "custom" && !custom)
        anchors.left: custom !== null

        // The window is the card plus room for its shadow on each side
        // (Theme.surface.shadowRoom), less where the screen's edge is closer:
        // the card itself stays where it was placed.
        readonly property int room: Theme.surface.shadowRoom
        readonly property real cardTop: custom ? Math.max(0, Math.min(custom.y, (screen?.height ?? 0) - card.height)) : Theme.panels.osdMargin
        readonly property real cardLeft: custom ? Math.max(0, Math.min(custom.x, (screen?.width ?? 0) - card.width)) : 0
        readonly property int padTop: custom ? Math.min(room, cardTop) : room
        readonly property int padLeft: custom ? Math.min(room, cardLeft) : room
        margins.top: cardTop - padTop
        margins.bottom: Theme.panels.osdMargin - room
        margins.left: custom ? cardLeft - padLeft : 0

        implicitWidth: card.width + padLeft + room
        implicitHeight: card.height + padTop + room

        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-osd"
        color: "transparent"

        // Empty mask = the window gets no clicks: they go straight through
        // to whatever is below. The OSD is just to look at, it never gets in the way.
        mask: Region {}

        Surface {
            id: card
            x: window.padLeft
            y: window.padTop

            width: content.implicitWidth + Theme.spacing.xl * 2
            // Without a title: a 48px pill. With one: two lines, so a less round card.
            height: content.hasTitle ? content.implicitHeight + Theme.spacing.md * 2 : Theme.panels.osdHeight
            radius: content.hasTitle ? Math.min(Theme.radius.lg * 2, Theme.radius.pill(height)) : Theme.radius.pill(height)

            PanelEnter { id: opening; target: card }

            OsdContent {
                id: content
                anchors.centerIn: parent
                icon: Osd.icon
                value: Osd.value
                label: Osd.label
                title: Osd.title
                highlight: Osd.highlight
                muted: Osd.muted
            }
        }
    }
}
