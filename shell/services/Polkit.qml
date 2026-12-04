pragma Singleton

import Quickshell
import Quickshell.Services.Polkit
import QtQuick
import qs.config

// Polkit authentication agent: when an app asks for admin rights (pkexec,
// mounting a disk, changing a system setting...), polkit asks the session's
// agent to show a password prompt — that's us. Without an agent those requests
// just fail. The prompt itself: panels/PolkitDialog.qml.
//
// Only ONE agent per session: while another one is registered (e.g. Noctalia's),
// ours can't register (registered = false) and that one shows the prompts.
//
//   test:  pkexec true
Singleton {
    id: root

    PolkitAgent {
        id: agent
    }

    readonly property bool registered: agent.isRegistered
    // The request being answered right now (null = none)
    readonly property AuthFlow flow: agent.flow
    readonly property bool active: agent.isActive && flow !== null

    property string password: ""
    property string error: ""
    // Password sent, waiting for polkit's answer
    readonly property bool checking: flow !== null && !flow.isResponseRequired && !flow.isCompleted

    // A new request: clean slate
    onFlowChanged: {
        password = "";
        error = "";
    }

    Connections {
        target: root.flow
        function onAuthenticationFailed() {
            root.error = I18n.t("Senha incorreta");
            root.password = "";
        }
        // Messages from PAM (e.g. "account locked"); errors replace ours
        function onSupplementaryMessageChanged() {
            if (root.flow.supplementaryIsError && root.flow.supplementaryMessage)
                root.error = root.flow.supplementaryMessage;
        }
    }

    function submit() {
        if (!flow || !flow.isResponseRequired || password === "") return;
        error = "";
        flow.submit(password);
        password = "";
    }

    function cancel() {
        if (flow && !flow.isCompleted) flow.cancelAuthenticationRequest();
    }
}
