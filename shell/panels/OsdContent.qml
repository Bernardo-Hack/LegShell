import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components

// What the OSD card shows: an optional title on top, then the icon, a level
// bar and the value. Used by OsdPopup (bound to services/Osd.qml) and by the
// position editor's sample, so both are the same size.
//
//   OsdContent { icon: "volume-2"; value: 0.5; label: "50%" }
ColumnLayout {
    id: root

    property string icon
    property real value: -1            // 0–1; -1 = no bar (just icon + label)
    property string label
    property string title              // "" = none (e.g. "ECHO NANO" above the volume)
    property bool highlight: false     // primary color (e.g. caps lock on)
    property bool muted: false         // greyed-out bar

    readonly property bool hasBar: value >= 0
    readonly property bool hasTitle: title !== ""

    spacing: Theme.spacing.xs

    HintText {
        Layout.alignment: Qt.AlignHCenter
        Layout.maximumWidth: 320
        visible: root.hasTitle
        text: root.title
        elide: Text.ElideRight
        color: Theme.colors.surfaceVariantText
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: Theme.spacing.md

        Icon {
            name: root.icon
            size: 20
            color: root.highlight ? Theme.colors.primary : Theme.colors.secondary
        }

        // Level bar (only when there's a value)
        Rectangle {
            visible: root.hasBar
            implicitWidth: Theme.panels.osdBarWidth
            implicitHeight: 6
            radius: 3
            color: Theme.colors.surfaceVariant

            Rectangle {
                height: parent.height
                radius: parent.radius
                width: parent.width * Math.min(1, Math.max(0, root.value))
                color: root.muted ? Theme.colors.outline : Theme.colors.primary
                Behavior on width { Anim { duration: Theme.anim.fast } }
            }
        }

        BarText {
            text: root.label
            // With a bar: fixed width so "5%" → "100%" doesn't make the pill jump
            Layout.preferredWidth: root.hasBar ? Theme.panels.osdLabelWidth : implicitWidth
            // Long song names: cut with "…" instead of stretching the OSD
            Layout.maximumWidth: 360
            elide: Text.ElideRight
            horizontalAlignment: root.hasBar ? Text.AlignRight : Text.AlignLeft
            color: root.highlight ? Theme.colors.primary : Theme.colors.surfaceText
        }
    }
}
