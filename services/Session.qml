pragma Singleton

import Quickshell
import QtQuick

// Ações de sessão (bloquear, sair, desligar...) e o estado do menu.
// Qualquer lugar pode abrir o menu: botão da barra, atalho (via IPC), etc.
Singleton {
    id: root

    property bool menuOpen: false

    function openMenu() { menuOpen = true; }
    function closeMenu() { menuOpen = false; }
    function toggleMenu() { menuOpen = !menuOpen; }

    // Mesmas ações e contagens do seu Noctalia.
    //   countdown: segundos de espera antes de executar (0 = na hora)
    //   destructive: aparece em vermelho
    readonly property var actions: [
        {
            label: "Bloquear", icon: "lock", countdown: 0,
            // TEMPORÁRIO: usa a tela de bloqueio do Noctalia até termos a nossa (Fase 5)
            command: ["noctalia", "msg", "session", "lock"]
        },
        {
            label: "Sair", icon: "log-out", countdown: 0,
            // Encerra a sessão pelo systemd-logind (não depende do formato da config do Hyprland)
            command: ["sh", "-c", "loginctl terminate-session \"$XDG_SESSION_ID\""]
        },
        {
            label: "Suspender", icon: "moon", countdown: 3,
            // Bloqueia antes, pra ninguém pegar a sessão aberta quando acordar
            command: ["sh", "-c", "noctalia msg session lock; sleep 1; systemctl suspend"]
        },
        {
            label: "Reiniciar", icon: "rotate-ccw", countdown: 3,
            command: ["systemctl", "reboot"]
        },
        {
            label: "Desligar", icon: "power", countdown: 3, destructive: true,
            command: ["systemctl", "poweroff"]
        }
    ]

    function run(action) {
        closeMenu();
        Quickshell.execDetached(action.command);
    }
}
