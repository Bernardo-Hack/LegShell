import Quickshell
import QtQuick
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.bar.widgets
import qs.bar.parts

Loader {
    id: slot

    property string widget
    property var screen: null
    property bool vertical: false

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

    Binding {
        target: slot.item
        property: "vertical"
        value: slot.vertical
        when: slot.item !== null && slot.item.vertical !== undefined
    }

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
