import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.bar.parts

GridLayout {
    id: root
    property bool vertical: false
    flow: vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
    readonly property string tip: [
        Privacy.mic ? I18n.t("Usando o microfone: %1", Privacy.micApps) : "",
        Privacy.camera ? I18n.t("Usando a câmera: %1", Privacy.videoApps) : "",
        Privacy.screen ? I18n.t("Compartilhando a tela: %1", Privacy.videoApps) : ""
    ].filter(t => t).join("\n")
    readonly property bool wanted: Privacy.active
    rowSpacing: 0
    columnSpacing: 0

    BarItem {
        visible: Privacy.mic
        icon: "mic"
        iconColor: Theme.colors.error
        text: root.vertical ? "" : Privacy.micApps
        textColor: Theme.colors.error
        maxTextWidth: 140
        vertical: root.vertical
        onClicked: Run.app(["pavucontrol", "--tab=2"])
    }

    BarItem {
        visible: Privacy.camera
        icon: "camera"
        iconColor: Theme.colors.error
        text: root.vertical ? "" : Privacy.screen ? "" : Privacy.videoApps
        textColor: Theme.colors.error
        maxTextWidth: 140
        vertical: root.vertical
    }

    BarItem {
        visible: Privacy.screen
        icon: "screen-share"
        iconColor: Theme.colors.error
        text: root.vertical ? "" : Privacy.videoApps
        textColor: Theme.colors.error
        maxTextWidth: 140
        vertical: root.vertical
    }
}
