import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.bar.parts

BarItem {
    readonly property string tip: I18n.t("Manter acordado (clique para desligar)")
    readonly property bool wanted: Idle.keepAwake
    icon: "coffee"
    iconColor: Theme.colors.tertiary
    onClicked: Idle.keepAwake = false
}
