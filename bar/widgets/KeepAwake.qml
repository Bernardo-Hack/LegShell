import QtQuick
import qs.theme
import qs.components
import qs.services

// Coffee cup on the bar, only while "Manter acordado" is on (the PC won't lock,
// turn the screens off or suspend by itself). Click = turn it off.
// Turned on in the launcher: Hardware → Energia (or qs ipc call idle toggleKeepAwake).
BarItem {
    // Off on this monitor (Configurações → Barra; the bar sets it). Not
    // "visible": this widget also hides itself (below)
    property bool shown: true
    visible: shown && Idle.keepAwake
    icon: "coffee"
    iconColor: Theme.colors.tertiary
    onClicked: Idle.keepAwake = false
}
