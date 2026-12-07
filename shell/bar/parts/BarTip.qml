import QtQuick
import qs.components
import qs.services

HoverHandler {
    id: tip

    property string text
    property Item anchor: parent

    onHoveredChanged: {
        if (hovered) Tooltip.show(anchor, text);
        else Tooltip.hide(anchor);
    }
    onTextChanged: {
        if (hovered) Tooltip.show(anchor, text);
    }
}
