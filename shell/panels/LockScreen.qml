import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.components
import qs.services

// Lock screen (services/Lock.qml has the state and the password check).
//   real lock: WlSessionLock (ext-session-lock) — one surface per monitor, and
//              Hyprland shows nothing else until it unlocks
//   preview:   the same content in a normal overlay window, without locking
Scope {
    WlSessionLock {
        locked: Lock.locked

        WlSessionLockSurface {
            // Transparent: LockContent paints the (opaque) background itself, and
            // when it fades out the desktop shows through (session_lock_xray)
            color: "transparent"
            LockContent {
                anchors.fill: parent
                auth: Lock
            }
        }
    }

    LazyLoader {
        active: Lock.preview

        OverlayWindow {
            screen: Screens.focused
            name: "qs-lock-preview"

            LockContent {
                anchors.fill: parent
                auth: Lock
                preview: true
            }
        }
    }
}
