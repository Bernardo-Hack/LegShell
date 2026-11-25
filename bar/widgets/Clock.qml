import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

RowLayout {
    spacing: Theme.spacing.sm

    Capsule {
        Icon {
            name: "calendar"
            color: Theme.colors.primary
        }

        BarText {
            text: Qt.formatDateTime(Time.date, "yyyy-MM-dd")
        }
    }

    Capsule {
        BarText {
            text: Qt.formatDateTime(Time.date, "hh:mm:ssAP")
        }
        
        Icon {
            name: "clock"
            color: Theme.colors.primary
        }
    }
}
