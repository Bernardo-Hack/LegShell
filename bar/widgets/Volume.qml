import Quickshell
import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.bar.parts

// Volume of the default output.
//   scroll = ±5%   |   click = mute   |   right click = pavucontrol
BarItem {

    // Floating hint (BarWidget shows it with the mouse over the widget)
    readonly property string tip: (Audio.muted ? I18n.t("Mudo") : I18n.t("Volume %1%", Audio.percent))
        + (Audio.sinkName ? "\n" + Audio.sinkName : "")
    // Only shown when it has something to show (the bar reads it:
    // bar/BarWidget.qml)
    readonly property bool wanted: Audio.ready
    icon: {
        if (Audio.muted || Audio.percent === 0) return "volume-x";
        if (Audio.percent < 34) return "volume";
        if (Audio.percent < 67) return "volume-1";
        return "volume-2";
    }
    iconColor: Audio.muted ? Theme.colors.outline : Theme.colors.secondary
    text: `${Audio.percent}%`
    textColor: Audio.muted ? Theme.colors.outline : Theme.colors.surfaceText

    onScrolled: steps => Audio.changeVolume(steps * 0.05)
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            // "uwsm app": becomes its own systemd unit, so it survives a shell restart
            Quickshell.execDetached(["uwsm", "app", "--", "pavucontrol"]);
        else
            Audio.toggleMute();
    }
}
