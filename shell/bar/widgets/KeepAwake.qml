import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.bar.parts

// Coffee cup on the bar, only while "Manter acordado" is on (the PC won't lock,
// turn the screens off or suspend by itself). Click = turn it off.
// Turned on in the launcher: Hardware → Energia (or qs -c legshell ipc call idle toggleKeepAwake).
BarItem {

    // Floating hint (BarWidget shows it with the mouse over the widget)
    readonly property string tip: I18n.t("Manter acordado (clique para desligar)")
    // Only shown when it has something to show (the bar reads it:
    // bar/BarWidget.qml)
    readonly property bool wanted: Idle.keepAwake
    icon: "coffee"
    iconColor: Theme.colors.tertiary
    onClicked: Idle.keepAwake = false
}
