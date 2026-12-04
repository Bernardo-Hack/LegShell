import Quickshell
import QtQuick
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.bar.widgets
import qs.bar.parts

// One of the bar's widgets, by its name (Preferences.barWidgets: "clock",
// "tray"...). The bar places them in its monitor's order (Preferences.barLayoutOf).
//
//   BarWidget { widget: "clock"; screen: window.screen }
//
// Its floating hint (Tooltip): the widget's "tip" property, if it has one.
// Turned off on this monitor (Configurações → Barra): not even created.
// Hidden while it has nothing to show — a widget says so in its own "wanted"
// (no player: no media). Not with its own "visible": inside something hidden
// that reads false, and it could never come back.
Loader {
    id: slot

    property string widget
    property var screen: null

    readonly property bool on: Preferences.barWidget(screen?.name ?? "", widget)
    readonly property bool wanted: on && (item?.wanted ?? true)

    active: on
    visible: wanted
    sourceComponent: ({
        stats: stats,
        workspaces: workspaces,
        window: activeWindow,
        date: date,
        launcher: launcher,
        clock: clock,
        privacy: privacy,
        media: media,
        tray: tray,
        keepawake: keepAwake,
        notifications: notifications,
        network: network,
        volume: volume,
        power: power
    })[widget] ?? null

    BarTip { text: slot.item?.tip ?? "" }

    Component { id: stats; SystemStats {} }
    Component { id: workspaces; Workspaces { screen: slot.screen } }
    Component { id: activeWindow; ActiveWindow {} }
    Component { id: date; Date {} }
    Component {
        id: launcher
        IconButton {
            readonly property string tip: I18n.t("Launcher (Super+Espaço)")
            icon: "layout-grid"
            iconColor: Theme.colors.secondary
            onClicked: Launcher.toggle()
        }
    }
    Component { id: clock; Clock {} }
    Component { id: privacy; PrivacyIndicator {} }
    Component { id: media; MediaPlayer {} }
    Component { id: tray; Tray {} }
    Component { id: keepAwake; KeepAwake {} }
    Component { id: notifications; NotificationBell {} }
    Component { id: network; NetworkIndicator {} }
    Component { id: volume; Volume {} }
    Component {
        id: power
        IconButton {
            readonly property string tip: I18n.t("Sessão: bloquear, sair, reiniciar, desligar")
            icon: "power"
            iconColor: Theme.colors.error
            onClicked: Session.toggleMenu()
        }
    }
}
