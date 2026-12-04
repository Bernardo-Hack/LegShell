pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import Quickshell.Services.Pam
import QtQuick
import qs.config

// Login screen logic (the screen: greeter.qml + panels/LockContent.qml, the same
// one the lock screen uses). Same interface as services/Lock.qml (password, error,
// checking, unlocking, submit...), so LockContent works with either.
//
// Real login: greetd runs greeter/session.sh → a minimal Hyprland → greeter.qml.
//   createSession(user) → greetd asks for the password (authMessage) → respond()
//   → readyToLaunch → fade → launch(the chosen session) → the shell quits.
//
// Preview (greetd not there, i.e. run inside your session for testing):
//   the password is checked with PAM like the lock screen; right = fade and quit.
//   Power buttons do nothing.
//
//   QS_GREETER=1 qs -p ~/.config/quickshell/legshell/greeter.qml   (with your synced look)
//   qs -p ~/.config/quickshell/legshell/greeter.qml                 (with your normal look)
Singleton {
    id: root

    // false = preview
    readonly property bool real: Greetd.available

    property string user: Preferences.appearance?.user || Quickshell.env("USER")
    property string password: ""
    property string error: ""
    property bool checking: false

    property bool unlocking: false
    readonly property int fadeDuration: 400

    // ===== Sessions (/usr/share/wayland-sessions/*.desktop) =====
    // [{ file: "hyprland-uwsm", name: "Hyprland (uwsm-managed)", exec, desktopNames }]
    property var sessions: []
    property int sessionIndex: 0
    readonly property var session: sessions[sessionIndex] ?? null

    function nextSession(step: int) {
        if (sessions.length > 0) sessionIndex = (sessionIndex + step + sessions.length) % sessions.length;
    }

    // One line per file: path \t Name \t Exec \t DesktopNames
    readonly property string sessionsAwk: `
        FNR == 1 { if (n) print f "\\t" n "\\t" e "\\t" d; f = FILENAME; n = e = d = "" }
        /^Name=/ && !n { n = substr($0, 6) }
        /^Exec=/ && !e { e = substr($0, 6) }
        /^DesktopNames=/ && !d { d = substr($0, 14) }
        END { if (n) print f "\\t" n "\\t" e "\\t" d }`

    Process {
        running: true
        // sh only for the * (glob)
        command: ["sh", "-c", 'exec awk -F= "$1" /usr/share/wayland-sessions/*.desktop', "sh", root.sessionsAwk]
        stdout: StdioCollector {
            onStreamFinished: {
                root.sessions = text.trim().split("\n").filter(l => l).map(l => {
                    const [path, name, exec, desktopNames] = l.split("\t");
                    return { file: path.split("/").pop().replace(/\.desktop$/, ""), name, exec, desktopNames: desktopNames ?? "" };
                }).filter(s => s.exec);
                // The last one used; else the uwsm one (what this machine uses); else the first
                const last = root.sessions.findIndex(s => s.file === remembered.session);
                const uwsm = root.sessions.findIndex(s => s.file.includes("uwsm"));
                root.sessionIndex = last >= 0 ? last : Math.max(0, uwsm);
            }
        }
    }

    // ===== Remembered between logins: last user and session =====
    // In greeterDir/state (only the greeter user can write there)
    FileView {
        path: Preferences.greeterDir + "/state/last.json"
        blockLoading: true
        printErrors: false
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: remembered
            property string user: ""
            property string session: ""
        }
    }
    Component.onCompleted: if (remembered.user) user = remembered.user

    // ===== Login =====
    function submit() {
        if (checking || unlocking || password === "" || user === "") return;
        error = "";
        checking = true;
        if (real) Greetd.createSession(user);
        else pam.start();
    }

    // Esc: in the preview it closes (with the fade); for real it just clears
    function closePreview() {
        if (real) { password = ""; return; }
        if (unlocking) return;
        pam.abort();
        startUnlock();
    }

    function startUnlock() {
        unlocking = true;
        finish.restart();
    }

    Timer {
        id: finish
        interval: root.fadeDuration
        onTriggered: {
            if (!root.real) { Qt.quit(); return; }
            const s = root.session;
            remembered.user = root.user;
            remembered.session = s?.file ?? "";
            // The .desktop Exec split into words, WITHOUT "sh -c": greetd joins the
            // list with spaces and runs it in its own "sh -c 'exec …'" (sourcing
            // /etc/profile). ["sh", "-c", "…"] would turn into "sh -c exec uwsm …",
            // which runs just "exec" — the session closed on the spot.
            const command = (s?.exec ?? "start-hyprland").replace(/%[a-zA-Z]/g, "").trim().split(/\s+/);
            Greetd.launch(command, [
                "XDG_SESSION_TYPE=wayland",
                `XDG_SESSION_DESKTOP=${s?.file ?? "hyprland"}`,
                `XDG_CURRENT_DESKTOP=${s?.desktopNames || "Hyprland"}`
            ]);
        }
    }

    function failed(message: string) {
        error = message;
        password = "";
        checking = false;
    }

    Connections {
        target: Greetd
        enabled: root.real

        function onAuthMessage(message, isError, responseRequired, echoResponse) {
            if (responseRequired) Greetd.respond(root.password);
            else if (isError) root.error = message;
        }
        function onAuthFailure(message) {
            root.failed(I18n.t("Senha incorreta"));
        }
        function onReadyToLaunch() {
            root.checking = false;
            root.startUnlock();
        }
        function onError(err) {
            root.failed(I18n.t("Erro no login: %1", err));
            if (Greetd.state !== GreetdState.Inactive) Greetd.cancelSession();
        }
    }

    // Preview: same check as the lock screen
    PamContext {
        id: pam
        config: "login"
        user: root.user
        onPamMessage: if (responseRequired) respond(root.password)
        onCompleted: result => {
            if (result === PamResult.Success) {
                root.checking = false;
                root.startUnlock();
            } else {
                root.failed(I18n.t("Senha incorreta"));
            }
        }
        onError: root.failed(I18n.t("Erro ao verificar a senha"))
    }

    // ===== Power (login screen only) =====
    function power(action: string) {
        if (real) Quickshell.execDetached(["systemctl", action]);   // "poweroff" | "reboot"
    }
}
