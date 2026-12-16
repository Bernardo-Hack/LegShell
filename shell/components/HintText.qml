import QtQuick
import qs.theme

// Secondary text: small, regular weight, in the muted outline color. For
// hints, captions, units and the second line under a title.
//
//   HintText { text: I18n.t("pausado") }
//   HintText { text: detail; color: Theme.colors.surfaceVariantText }
//
// It's a BarText: any Text property still works.
BarText {
    bold: false
    font.pixelSize: Theme.font.size.small
    color: Theme.colors.outline
}
