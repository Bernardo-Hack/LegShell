import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher

// --- label: small title inside the page ---
BarText {
    property var row
    property int rowIndex
    topPadding: Theme.spacing.md
    leftPadding: Theme.spacing.sm
    text: (row?.title ?? "").toUpperCase()
    font.pixelSize: Theme.font.size.small
    font.letterSpacing: 1
    color: Theme.colors.outline
}
