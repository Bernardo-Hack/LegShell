import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

RowLayout {
    spacing: Theme.spacing.sm

    Capsule {
        BarText {
            text: Qt.formatDateTime(Time.date, "hh:mm:ss")
        }
        
        Icon {
            name: "clock"
            color: Theme.colors.primary
        }
    }
}
