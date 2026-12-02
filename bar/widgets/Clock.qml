import QtQuick
import qs.theme
import qs.components
import qs.services

// The time (and a running timer / stopwatch); a click opens the clock panel
// (ClockPopup: clock, timer, stopwatch).
Capsule {
    id: capsule

    clickable: true
    onClicked: clock.toggle(capsule)

    // A timer or the stopwatch going: shown first (paused = dimmed)
    Icon {
        visible: Timers.timerActive || Timers.stopwatchActive
        name: Timers.timerActive ? "hourglass" : "timer"
        color: (Timers.timerActive ? Timers.timerRunning : Timers.stopwatchRunning) ? Theme.colors.primary : Theme.colors.outline
    }
    BarText {
        visible: Timers.timerActive || Timers.stopwatchActive
        text: Timers.timerActive ? Timers.timerText() : Timers.clock(Timers.stopwatchElapsed / 1000)
        color: (Timers.timerActive ? Timers.timerRunning : Timers.stopwatchRunning) ? Theme.colors.primary : Theme.colors.outline
    }

    BarText {
        text: Qt.formatDateTime(Time.date, "hh:mm:ss")
    }

    Icon {
        name: "clock"
        color: Theme.colors.primary
    }

    ClockPopup {
        id: clock
    }
}
