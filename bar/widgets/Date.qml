import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import "../../config/TimeUtil.js" as TimeUtil
import qs.bar.parts
import qs.bar.popups

// Today's date; a click opens the month calendar (CalendarPopup).
Capsule {
    id: capsule

    // Floating hint (BarWidget shows it with the mouse over the widget)
    readonly property string tip: TimeUtil.capitalize(Time.minute.toLocaleDateString(Qt.locale(I18n.locale), Locale.LongFormat))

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
