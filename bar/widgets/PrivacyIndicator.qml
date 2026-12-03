import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.theme
import qs.components
import qs.services

// Red icons on the bar while the microphone, the camera or a screen share is
// in use (services/Privacy.qml), with the app's name when it's known.
// Click on the microphone = pavucontrol's "Recording" tab (who is recording).
RowLayout {
    // Off on this monitor (Configurações → Barra; the bar sets it). Not
    // "visible": this widget also hides itself (below)
    property bool shown: true
    visible: shown && Privacy.active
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
