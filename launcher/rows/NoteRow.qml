import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher

// --- note: a paragraph of explanation ---
BarText {
    property var row
    property int rowIndex
    text: row?.title ?? ""
    bold: false
    wrapMode: Text.Wrap
    color: Theme.colors.surfaceVariantText
}
