import QtQuick
import qs.components
import qs.services

// A floating hint for the item it's in (services/Tooltip.qml): shown while
// the mouse is over it. "" = none.
//
//   BarTip { text: I18n.t("Volume %1%", Audio.percent) }
//
// Every bar widget gets one from BarWidget, with the widget's "tip"
// property; inner parts (a tray icon, a workspace) can have their own.
HoverHandler {
    id: tip

    property string text
    // The box hangs from this one
    property Item anchor: parent

    onHoveredChanged: {
        if (hovered) Tooltip.show(anchor, text);
        else Tooltip.hide(anchor);
    }
    onTextChanged: {
        if (hovered) Tooltip.show(anchor, text);
    }
}
