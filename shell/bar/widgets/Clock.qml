import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.bar.parts
import qs.bar.popups

Capsule {
    id: capsule

    readonly property string tip: [
        Timers.timerActive ? I18n.t("Timer: %1", Timers.timerText()) + (Timers.timerPaused ? " " + I18n.t("(pausado)") : "") : "",
        Timers.stopwatchActive ? I18n.t("Cronômetro: %1", Timers.clock(Timers.stopwatchElapsed / 1000)) + (Timers.stopwatchRunning ? "" : " " + I18n.t("(pausado)")) : "",
        I18n.t("Clique: relógio, timer e cronômetro")
    ].filter(t => t).join("\n")

    clickable: true
    onClicked: clock.toggle(capsule)

    Icon {
        name: "clock"
        color: Theme.colors.primary
    }
    
    BarText {
        text: Qt.formatDateTime(Time.date, capsule.vertical ? "hh\nmm" : "hh:mm")
        horizontalAlignment: Text.AlignHCenter
        lineHeight: capsule.vertical ? 0.85 : 1
    }

    Icon {
        visible: Timers.timerActive || Timers.stopwatchActive
        name: Timers.timerActive ? "hourglass" : "timer"
        color: (Timers.timerActive ? Timers.timerRunning : Timers.stopwatchRunning) ? Theme.colors.primary : Theme.colors.outline
    }

    BarText {
        visible: (Timers.timerActive || Timers.stopwatchActive) && !capsule.vertical
        text: Timers.timerActive ? Timers.timerText() : Timers.clock(Timers.stopwatchElapsed / 1000)
        color: (Timers.timerActive ? Timers.timerRunning : Timers.stopwatchRunning) ? Theme.colors.primary : Theme.colors.outline
    }
    
    ClockPopup {
        id: clock
    }
}
