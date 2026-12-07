pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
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
// the same as a text-console login.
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

    // What's typed, shared by every monitor's field
    property string password: ""
    property string error: ""
    readonly property bool checking: pam.active
    readonly property string user: Quickshell.env("USER")

    // Shown in any mode (locked or preview)
    readonly property bool showing: locked || preview

    // Right password: the screen fades out first (LockContent watches this),
    // THEN the lock is released — so it doesn't just cut to the desktop.
    property bool unlocking: false
    readonly property int fadeDuration: 400

    function lock() {
        if (locked) return;
        unlocking = false;
        preview = false;
        password = "";
        error = "";
        marker.setText("locked");
        locked = true;
    }

    function openPreview() {
        if (locked) return;
        unlocking = false;
        password = "";
        error = "";
        preview = true;
    }

    // Esc in the preview: same fade as a real unlock, without the "correct" OSD
    function closePreview() {
        if (!preview || unlocking) return;
        pam.abort();
        passwordOk = false;
        startUnlock();
    }

    function submit() {
        if (pam.active || password === "") return;
        error = "";
        pam.start();
    }

    // true when the fade is because of a right password (the preview then shows
    // "Senha correta"); false when the preview is just being closed
    property bool passwordOk: false

    // Password accepted (or preview closed): fade, then release
    function startUnlock() {
        unlocking = true;
        releaseLater.restart();
    }

    Timer {
        id: releaseLater
        interval: root.fadeDuration
        onTriggered: root.unlocked()
    }

    function unlocked() {
        unlocking = false;
        const wasPreview = preview;
        password = "";
        error = "";
        if (locked) {
            marker.setText("");
            locked = false;
        }
        preview = false;
        if (wasPreview && passwordOk) Osd.show("lock-open", I18n.t("Senha correta"), -1, true, I18n.t("Pré-visualização do bloqueio"));
        passwordOk = false;
    }

    PamContext {
        id: pam
        config: "login"

        // PAM asks for the password (a "response") → give it what was typed
        onPamMessage: {
            if (responseRequired) respond(root.password);
        }

        onCompleted: result => {
            if (result === PamResult.Success) {
                root.passwordOk = true;
                root.startUnlock();
            } else {
                root.error = result === PamResult.MaxTries
                    ? I18n.t("Muitas tentativas. Espere um pouco.")
                    : I18n.t("Senha incorreta");
                root.password = "";
            }
        }

        onError: err => {
            root.error = I18n.t("Erro ao verificar a senha");
            root.password = "";
        }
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
