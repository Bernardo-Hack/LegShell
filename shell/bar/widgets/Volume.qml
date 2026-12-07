import Quickshell
import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.bar.parts

BarItem {
    readonly property string tip: (Audio.muted ? I18n.t("Mudo") : I18n.t("Volume %1%", Audio.percent))
        + (Audio.sinkName ? "\n" + Audio.sinkName : "")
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
            Run.app(["pavucontrol"]);
        else
            Audio.toggleMute();
    }
}
