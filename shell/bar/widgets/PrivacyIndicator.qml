import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.bar.parts

RowLayout {
    readonly property string tip: [
        Privacy.mic ? I18n.t("Usando o microfone: %1", Privacy.micApps) : "",
        Privacy.camera ? I18n.t("Usando a câmera: %1", Privacy.videoApps) : "",
        Privacy.screen ? I18n.t("Compartilhando a tela: %1", Privacy.videoApps) : ""
    ].filter(t => t).join("\n")
    readonly property bool wanted: Privacy.active
    spacing: 0

    BarItem {
        visible: Privacy.mic
        icon: "mic"
        iconColor: Theme.colors.error
        text: Privacy.micApps
        textColor: Theme.colors.error
        maxTextWidth: 140
        onClicked: Run.app(["pavucontrol", "--tab=2"])
    }

    BarItem {
        visible: Privacy.camera
        icon: "camera"
        iconColor: Theme.colors.error
        text: Privacy.screen ? "" : Privacy.videoApps
        textColor: Theme.colors.error
        maxTextWidth: 140
    }

    BarItem {
        visible: Privacy.screen
        icon: "screen-share"
        iconColor: Theme.colors.error
        text: Privacy.videoApps
        textColor: Theme.colors.error
        maxTextWidth: 140
    }
}
