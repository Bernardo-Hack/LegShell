pragma Singleton

import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick

// What's using the microphone, the camera or sharing the screen right now
// (bar/widgets/PrivacyIndicator.qml shows it). Mostly event-driven:
//   microphone  PipeWire streams recording audio ("Stream/Input/Audio"),
//               minus the ones that only listen to an output (cava, meters)
//   screen      Hyprland's "screencast" event + the portal's PipeWire video node
//   camera      the webcam driver's use count (/sys/module/uvcvideo/refcnt,
//               read every 2 s: Discord / Chrome open /dev/video* directly,
//               without PipeWire); the app's name when it goes through PipeWire
Singleton {
    id: root

    // Streams need their properties (media.class, app name): only those are
    // bound (plus video nodes: type & 2 = PwNodeType's Video flag)
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream || (n.type & 2))
    PwObjectTracker { objects: root.streams }

    function appName(n): string {
        const p = n.properties ?? {};
        return p["application.name"] || p["application.process.binary"] || n.description || n.name || "";
    }

    // Recording audio, and not just listening to what's playing
    readonly property var ignoredRecorders: /^(cava|pulseaudio volume control|pavucontrol|quickshell|qs)$/i
    readonly property var micUsers: streams.filter(n => {
        const p = n.properties ?? {};
        return p["media.class"] === "Stream/Input/Audio"
            && p["stream.capture.sink"] !== "true"
            && !ignoredRecorders.test(appName(n));
    })

    // Apps receiving video (the camera or a shared screen) through PipeWire
    readonly property var videoUsers: streams.filter(n => (n.properties ?? {})["media.class"] === "Stream/Input/Video")

    // The portal's screen-share source (xdg-desktop-portal-hyprland)
    readonly property bool screenNode: streams.some(n => {
        const p = n.properties ?? {};
        return p["media.class"] === "Video/Source" && /xdph|portal/i.test(`${n.name} ${appName(n)}`);
    })
    property bool screencastEvent: false
    Connections {
        target: Hyprland
        // "screencast>>1,0" = started (0 = a monitor, 1 = a window); "0,…" = stopped
        function onRawEvent(event) {
            if (event.name === "screencast") root.screencastEvent = event.data.startsWith("1");
        }
    }

    // Camera: how many have the webcam driver open
    property int cameraOpens: 0
    FileView {
        id: uvc
        path: "/sys/module/uvcvideo/refcnt"
        printErrors: false
        onLoaded: root.cameraOpens = parseInt(text()) || 0
    }
    // Every 2 s, on the shell's clock tick (no timer of its own)
    Connections {
        target: Time
        function onDateChanged() {
            if (Time.date.getSeconds() % 2 === 0) uvc.reload();
        }
    }

    // ===== What the bar shows =====
    readonly property bool mic: micUsers.length > 0
    readonly property bool camera: cameraOpens > 0
    readonly property bool screen: screenNode || screencastEvent
    readonly property bool active: mic || camera || screen

    function names(list): string {
        return [...new Set(list.map(n => appName(n)).filter(s => s))].join(", ");
    }
    readonly property string micApps: names(micUsers)
    // (with a shared screen, the video apps are the ones watching it)
    readonly property string videoApps: names(videoUsers)
}
