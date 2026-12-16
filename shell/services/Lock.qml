pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

// Lock screen state (the screen itself: panels/LockScreen.qml).
//
//   qs -c legshell ipc call lock lock      → locks the session (ext-session-lock: Hyprland
//                                guarantees nothing gets past it)
//   qs -c legshell ipc call lock preview   → the same screen in a NORMAL window, without locking.
//                                The password IS checked (PAM): use it to make sure
//                                yours works before relying on the real lock. Esc closes.
//
// The password is checked by PAM with the "login" service (/etc/pam.d/login),
// the same as a text-console login (services/PasswordAuth.qml).
Singleton {
    id: root

    // Survives a reload / restart: while locked, a marker file exists, and a new
    // instance starts already locked (otherwise reloading the shell — which
    // happens on every config edit — would drop the lock).
    FileView {
        id: marker
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-locked"
        blockLoading: true
        printErrors: false   // not existing = not locked: nothing to warn about
    }

    property bool locked: marker.text().trim() === "locked"
    property bool preview: false

    // The password, its check and the fade (LockContent's "auth" interface)
    PasswordAuth {
        id: auth
        // Right password: fade, then release
        onAccepted: {
            root.passwordOk = true;
            startFade();
        }
        onFaded: root.unlocked()
    }
    property alias password: auth.password
    property alias error: auth.error
    readonly property bool checking: auth.checking
    readonly property bool unlocking: auth.unlocking
    readonly property int fadeDuration: auth.fadeDuration
    readonly property string user: auth.user

    function lock() {
        if (locked) return;
        auth.reset();
        preview = false;
        marker.setText("locked");
        locked = true;
    }

    function openPreview() {
        if (locked) return;
        auth.reset();
        preview = true;
    }

    // Esc in the preview: same fade as a real unlock, without the "correct" OSD
    function closePreview() {
        if (!preview || unlocking) return;
        auth.abort();
        passwordOk = false;
        auth.startFade();
    }

    function submit() { auth.check(); }

    // true when the fade is because of a right password (the preview then shows
    // "Senha correta"); false when the preview is just being closed
    property bool passwordOk: false

    function unlocked() {
        const wasPreview = preview;
        auth.reset();
        if (locked) {
            marker.setText("");
            locked = false;
        }
        preview = false;
        if (wasPreview && passwordOk) Osd.show("lock-open", I18n.t("Senha correta"), -1, true, I18n.t("Pré-visualização do bloqueio"));
        passwordOk = false;
    }

    // qs -c legshell ipc call lock lock | preview | closePreview | get
    // (There's no "unlock": only the password does that.)
    IpcHandler {
        target: "lock"

        function lock(): void { root.lock(); }
        function preview(): void { root.openPreview(); }
        // Closes the PREVIEW only (never unlocks a real lock)
        function closePreview(): void { root.closePreview(); }
        function get(): string { return root.locked ? "locked" : root.preview ? "preview" : "unlocked"; }
    }
}
