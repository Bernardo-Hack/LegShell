import Quickshell
import Quickshell.Services.Pam
import QtQuick
import qs.config

// The password part shared by the lock screen (services/Lock.qml) and the
// login screen (services/Greeter.qml): what's typed (every monitor's field
// shows the same), the error under it, the PAM check and the fade out once
// it's right.
//
//   PasswordAuth {
//       id: auth
//       user: "someone"
//       onAccepted: startFade()      // right password
//       onFaded: release()           // the screen has faded out
//   }
//   auth.check()                     // PAM "login" (/etc/pam.d/login), as a console login
//
// A wrong one sets error and clears the password.
Scope {
    id: root

    property string user: Quickshell.env("USER")
    property string password: ""
    property string error: ""
    readonly property bool checking: pam.active

    // Right password: the screen fades out first (LockContent watches
    // unlocking), THEN faded() — so it doesn't just cut away.
    property bool unlocking: false
    readonly property int fadeDuration: 400

    signal accepted()
    signal faded()

    function check() {
        if (pam.active || password === "") return;
        error = "";
        pam.start();
    }
    function abort() { pam.abort(); }

    function fail(message: string) {
        error = message;
        password = "";
    }
    // Back to empty (a new lock, a new preview)
    function reset() {
        unlocking = false;
        password = "";
        error = "";
    }

    function startFade() {
        unlocking = true;
        fade.restart();
    }
    Timer {
        id: fade
        interval: root.fadeDuration
        onTriggered: root.faded()
    }

    PamContext {
        id: pam
        config: "login"
        user: root.user

        // PAM asks for the password (a "response") → give it what was typed
        onPamMessage: if (responseRequired) respond(root.password)

        onCompleted: result => {
            if (result === PamResult.Success) root.accepted();
            else root.fail(result === PamResult.MaxTries ? I18n.t("Muitas tentativas. Espere um pouco.")
                                                         : I18n.t("Senha incorreta"));
        }
        onError: root.fail(I18n.t("Erro ao verificar a senha"))
    }
}
