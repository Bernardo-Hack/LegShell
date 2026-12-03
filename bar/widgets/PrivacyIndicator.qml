import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.bar.parts

// Red icons on the bar while the microphone, the camera or a screen share is
// in use (services/Privacy.qml), with the app's name when it's known.
// Click on the microphone = pavucontrol's "Recording" tab (who is recording).
RowLayout {

    // Floating hint (BarWidget shows it with the mouse over the widget)
    readonly property string tip: [
        Privacy.mic ? I18n.t("Usando o microfone: %1", Privacy.micApps) : "",
        Privacy.camera ? I18n.t("Usando a câmera: %1", Privacy.videoApps) : "",
        Privacy.screen ? I18n.t("Compartilhando a tela: %1", Privacy.videoApps) : ""
    ].filter(t => t).join("\n")
    // Only shown when it has something to show (the bar reads it:
    // bar/BarWidget.qml)
    readonly property bool wanted: Privacy.active
    spacing: 0

    BarItem {
        visible: Privacy.mic
        icon: "mic"
        iconColor: Theme.colors.error
        text: Privacy.micApps
        textColor: Theme.colors.error
        maxTextWidth: 140
        onClicked: Quickshell.execDetached(["uwsm", "app", "--", "pavucontrol", "--tab=2"])
    }

    BarItem {
        visible: Privacy.camera
        icon: "camera"
        iconColor: Theme.colors.error
        // Through PipeWire we know who; opened directly (Discord, Chrome...) we don't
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
