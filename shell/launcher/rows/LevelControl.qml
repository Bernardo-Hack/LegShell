import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services

RowLayout {
    id: level
    property real value
    property bool muted
    property bool canMute: true
    property string icon
    property string mutedIcon
    property string valueText: Math.round(value * 100) + "%"
    property real step: 0.05
    signal moved(real value)
    signal toggleMute

    Layout.fillWidth: true
    spacing: Theme.spacing.md

    IconButton {
        visible: level.canMute
        icon: level.muted ? level.mutedIcon : level.icon
        iconColor: level.muted ? Theme.colors.error : Theme.colors.surfaceText
        onClicked: level.toggleMute()
    }
    Slider {
        Layout.fillWidth: true
        value: level.value
        step: level.step
        muted: level.muted
        onMoved: v => level.moved(v)
    }
    BarText {
        Layout.preferredWidth: 48
        horizontalAlignment: Text.AlignRight
        text: level.valueText
        color: level.muted ? Theme.colors.outline : Theme.colors.surfaceText
    }
}
