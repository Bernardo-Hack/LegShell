import Quickshell
import QtQuick
import qs.theme
import qs.components
import qs.services

// Volume da saída padrão.
//   rolar = ±5%   |   clique = mudo   |   clique direito = pavucontrol
BarItem {
    icon: {
        if (Audio.muted || Audio.percent === 0) return "volume-x";
        if (Audio.percent < 34) return "volume";
        if (Audio.percent < 67) return "volume-1";
        return "volume-2";
    }
    iconColor: Audio.muted ? Theme.colors.outline : Theme.colors.secondary
    text: `${Audio.percent}%`
    textColor: Audio.muted ? Theme.colors.outline : Theme.colors.surfaceText

    visible: Audio.ready

    onScrolled: steps => Audio.changeVolume(steps * 0.05)
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            // "uwsm app": vira unidade própria do systemd, e não morre se a shell reiniciar
            Quickshell.execDetached(["uwsm", "app", "--", "pavucontrol"]);
        else
            Audio.toggleMute();
    }
}
