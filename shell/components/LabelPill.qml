import QtQuick
import qs.theme

// A short text in a pill of the panel's color, centered on its parent and
// readable over whatever is under it; cut with "…" when the parent is narrow.
// (The placement editor's "lista 40%" / "prévia 60%" on the launcher sample.)
//
//   LabelPill { text: "lista 40%" }
Rectangle {
    property alias text: label.text

    anchors.centerIn: parent
    width: Math.min(label.implicitWidth + Theme.spacing.md * 2, parent.width - Theme.spacing.sm * 2)
    height: label.implicitHeight + Theme.spacing.xs * 2 + 4
    radius: Theme.radius.pill(height)
    color: Theme.colors.panel
    z: 1

    BarText {
        id: label
        anchors { fill: parent; leftMargin: Theme.spacing.md; rightMargin: Theme.spacing.md }
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        bold: false
        color: Theme.colors.surfaceVariantText
    }
}
