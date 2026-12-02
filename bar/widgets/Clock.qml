import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

// The time; a click opens the analog clock (ClockPopup).
RowLayout {
    spacing: Theme.spacing.sm

    Capsule {
        id: capsule

        color: clockMouse.containsMouse ? Qt.alpha(Theme.colors.primary, 0.18) : Theme.colors.surfaceVariant
        Behavior on color { ColorAnim { duration: Theme.anim.fast } }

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
