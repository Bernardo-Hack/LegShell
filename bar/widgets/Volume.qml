import Quickshell
import QtQuick
import qs.theme
import qs.components
import qs.services

// Volume of the default output.
//   scroll = ±5%   |   click = mute   |   right click = pavucontrol
BarItem {
    // Off on this monitor (Configurações → Barra; the bar sets it). Not
    // "visible": this widget also hides itself (below)
    property bool shown: true
    icon: {
        if (Audio.muted || Audio.percent === 0) return "volume-x";
        if (Audio.percent < 34) return "volume";
        if (Audio.percent < 67) return "volume-1";
        return "volume-2";
    }
    iconColor: Audio.muted ? Theme.colors.outline : Theme.colors.secondary
    text: `${Audio.percent}%`
    textColor: Audio.muted ? Theme.colors.outline : Theme.colors.surfaceText

    visible: shown && Audio.ready

    onScrolled: steps => Audio.changeVolume(steps * 0.05)
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            // "uwsm app": becomes its own systemd unit, so it survives a shell restart
            Quickshell.execDetached(["uwsm", "app", "--", "pavucontrol"]);
        else
            Audio.toggleMute();
    }
}
