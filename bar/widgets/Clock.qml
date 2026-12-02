import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

// The time (and a running timer / stopwatch); a click opens the clock panel
// (ClockPopup: clock, timer, stopwatch).
RowLayout {
    spacing: Theme.spacing.sm

    Capsule {
        id: capsule

        color: clockMouse.containsMouse ? Qt.alpha(Theme.colors.primary, 0.18) : Theme.colors.surfaceVariant
        Behavior on color { ColorAnim { duration: Theme.anim.fast } }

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

        MouseArea {
            id: clockMouse
            parent: capsule
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: clock.toggle(capsule)
        }
    }

    ClockPopup {
        id: clock
    }
}
