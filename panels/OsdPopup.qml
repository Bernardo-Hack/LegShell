import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

// The OSD "pill", at the bottom center of the focused screen.
Scope {
    PanelWindow {
        id: window

        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

        // Stays visible during the fade-out (otherwise it would vanish at once).
        visible: Osd.visible || card.opacity > 0

        // Only "bottom": without left/right, layer-shell centers it horizontally.
        anchors.bottom: true
        margins.bottom: 96

        implicitWidth: card.width
        implicitHeight: card.height

        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-osd"
        color: "transparent"

        // Empty mask = the window gets no clicks: they go straight through
        // to whatever is below. The OSD is just to look at, it never gets in the way.
        mask: Region {}

        Rectangle {
            id: card

            readonly property bool hasBar: Osd.value >= 0
            readonly property color accent: Osd.highlight ? Theme.colors.primary : Theme.colors.surfaceText

            readonly property bool hasTitle: Osd.title !== ""

            width: Math.max(row.implicitWidth, hasTitle ? Math.min(title.implicitWidth, 320) : 0) + Theme.spacing.xl * 2
            // Without a title: a 48px pill. With one: two lines, so a less round card.
            height: hasTitle ? content.implicitHeight + Theme.spacing.md * 2 : 48
            radius: hasTitle ? Math.min(Theme.radius.lg * 2, Theme.radius.pill(height)) : Theme.radius.pill(height)
            color: Theme.colors.panel
            border.width: 1
            border.color: Qt.alpha(Theme.colors.outline, 0.5)

            // Same entrance/exit as the launcher: fades while growing from / shrinking
            // to 97%, with the shell's curve.
            opacity: Osd.visible ? 1 : 0
            scale: Osd.visible ? 1 : 0.97
            Behavior on opacity { Anim {} }
            Behavior on scale { Anim {} }

            ColumnLayout {
                id: content
                anchors.centerIn: parent
                spacing: Theme.spacing.xs

                // Device name (e.g. "ECHO NANO"), centered on top
                BarText {
                    id: title
                    Layout.alignment: Qt.AlignHCenter
                    Layout.maximumWidth: 320
                    visible: card.hasTitle
                    text: Osd.title
                    elide: Text.ElideRight
                    bold: false
                    font.pixelSize: Theme.font.size.small
                    color: Theme.colors.surfaceVariantText
                }

                RowLayout {
                    id: row
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Theme.spacing.md

                    Icon {
                        name: Osd.icon
                        size: 20
                        color: Osd.highlight ? Theme.colors.primary : Theme.colors.secondary
                    }

                    // Volume bar (only when there's a value)
                    Rectangle {
                        visible: card.hasBar
                        implicitWidth: 160
                        implicitHeight: 6
                        radius: 3
                        color: Theme.colors.surfaceVariant

                        Rectangle {
                            height: parent.height
                            radius: parent.radius
                            width: parent.width * Math.min(1, Math.max(0, Osd.value))
                            color: Osd.label === "Mudo" ? Theme.colors.outline : Theme.colors.primary
                            Behavior on width { Anim { duration: Theme.anim.fast } }
                        }
                    }

                    BarText {
                        text: Osd.label
                        // With a bar: fixed width so "5%" → "100%" doesn't make the pill jump
                        Layout.preferredWidth: card.hasBar ? 44 : implicitWidth
                        // Long song names: cut with "…" instead of stretching the OSD
                        Layout.maximumWidth: 360
                        elide: Text.ElideRight
                        horizontalAlignment: card.hasBar ? Text.AlignRight : Text.AlignLeft
                        color: Osd.highlight ? Theme.colors.primary : Theme.colors.surfaceText
                    }
                }
            }
        }
    }
}
