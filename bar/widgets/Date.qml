import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

// Today's date; a click opens the month calendar (CalendarPopup).
RowLayout {
    spacing: Theme.spacing.sm

    Capsule {
        id: capsule

        color: dateMouse.containsMouse ? Qt.alpha(Theme.colors.primary, 0.18) : Theme.colors.surfaceVariant
        Behavior on color { ColorAnim { duration: Theme.anim.fast } }

        Icon {
            name: "calendar"
            color: Theme.colors.primary
        }

        BarText {
            text: Qt.formatDateTime(Time.minute, "yyyy-MM-dd")
        }

        MouseArea {
            id: dateMouse
            parent: capsule
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: calendar.toggle(capsule)
        }
    }

    CalendarPopup {
        id: calendar
    }
}
