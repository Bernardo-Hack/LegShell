import Quickshell.Io
import QtQuick
import qs.theme
import qs.components
import qs.services

// Currently playing media, with the song's cover next to its name. Hidden when no player is open.
//   click = play/pause   |   right click = next   |   middle click = previous
//   scroll up/down = 5 s forward/back   |   Shift+scroll up/down = next/previous track
BarItem {
    id: root

    // Off on this monitor (Configurações → Barra; the bar sets it). Not
    // "visible": this widget also hides itself (below)
    property bool shown: true

    visible: shown && Media.hasPlayer && Media.label !== ""

    icon: Media.isPlaying ? "pause" : "play"
    iconColor: Theme.colors.secondary
    text: Media.label
    image: Media.artUrl
    bold: false
    maxTextWidth: 220

    // Is Shift held? The bar never has the keyboard focus, and on Wayland only
    // the focused window is told about Shift/Ctrl — so Qt always says "no" here.
    // Hyprland knows: ask it (hl.is_key_down). "hyprctl eval" only prints "ok",
    // so the answer comes back as an error message: "error: true" / "error: false".
    // The scroll steps wait in pendingSteps while it answers (a few ms).
    property int pendingSteps: 0
    onScrolled: steps => {
        pendingSteps += steps;
        if (!shiftCheck.running) shiftCheck.running = true;
    }
    Process {
        id: shiftCheck
        command: ["hyprctl", "eval", 'error(tostring(hl.is_key_down("Shift_L") or hl.is_key_down("Shift_R")), 0)']
        // Steps that came in after the answer was read: ask again for them
        onExited: if (root.pendingSteps !== 0) running = true
        stdout: StdioCollector {
            onStreamFinished: {
                const steps = root.pendingSteps;
                root.pendingSteps = 0;
                root.scrollMedia(steps, text.includes("true"));
            }
        }
    }

    function scrollMedia(steps: int, shift: bool) {
        if (steps === 0) return;
        if (!shift) return Media.seek(steps * 5);

        // Tracks: one per scroll, then a short pause, so a fast spin of the wheel
        // (or a touchpad swipe, many small steps) doesn't skip several songs.
        if (trackPause.running) return;
        if (steps > 0) Media.next();
        else Media.previous();
        trackPause.start();
    }
    Timer {
        id: trackPause
        interval: 400
    }

    onClicked: mouse => {
        if (mouse.button === Qt.RightButton) Media.next();
        else if (mouse.button === Qt.MiddleButton) Media.previous();
        else Media.togglePlaying();
    }
}
