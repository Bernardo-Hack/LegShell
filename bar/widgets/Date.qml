import QtQuick
import qs.theme
import qs.components
import qs.services

// Today's date; a click opens the month calendar (CalendarPopup).
Capsule {
    id: capsule

    clickable: true
    onClicked: calendar.toggle(capsule)

    Icon {
        name: "calendar"
        color: Theme.colors.primary
    }

    BarText {
        text: Qt.formatDateTime(Time.minute, "yyyy-MM-dd")
    }

    CalendarPopup {
        id: calendar
    }
}
