pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

// Starting other programs, in one place:
//   Run.app(["pavucontrol"])            an app (through uwsm when it's
//                                       installed: each app gets its own
//                                       systemd scope, like your keybinds)
//   Run.desktop(entry)                  a .desktop app (DesktopEntry)
//   Run.terminal(["nmtui"])             a program in the terminal
//   Run.terminal(["sh", "-c", c], true) ...that stays open after it ends
//   Run.scoped(["wl-copy", "--", text])  a helper that must outlive the shell
//
// The terminal: the one picked in Configurações → Aplicativos
// (Preferences.terminal), else $TERMINAL, else the first one installed from
// `order`. What's installed is looked up once, at startup (shell.qml starts
// this service with the shell: a lazy start would run the first app before
// knowing uwsm is there).
Singleton {
    id: root

    // How each known terminal runs a command: its name, then these, then the command
    readonly property var execArgs: ({
        kitty: ["-e"],
        alacritty: ["-e"],
        foot: [],
        ghostty: ["-e"],
        wezterm: ["start", "--"],
        konsole: ["-e"],
        "gnome-terminal": ["--"],
        xterm: ["-e"],
        "xdg-terminal-exec": []
    })
    // Tried in this order when none is picked ($TERMINAL first)
    readonly property var order: ["kitty", "alacritty", "foot", "ghostty", "wezterm", "konsole", "gnome-terminal", "xterm", "xdg-terminal-exec"]

    // What's installed (found at startup)
    property bool hasUwsm: false
    property var installed: []     // terminals found, in `order`
    readonly property string envTerminal: Quickshell.env("TERMINAL") ?? ""

    // The one picked in the settings, while it's installed ("" = automatic)
    readonly property string pickedTerminal: installed.includes(Preferences.terminal) ? Preferences.terminal : ""
    // The terminal in use
    readonly property string terminalName: {
        if (pickedTerminal) return pickedTerminal;
        const env = envTerminal.split("/").pop();
        if (env && installed.includes(env)) return env;
        return installed[0] ?? "kitty";
    }

    Process {
        running: true
        command: ["sh", "-c", 'command -v uwsm >/dev/null && echo "uwsm"; for t in "$@"; do command -v "$t" >/dev/null && echo "term:$t"; done; true',
                  "sh", ...root.order, ...(root.envTerminal ? [root.envTerminal.split("/").pop()] : [])]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                root.hasUwsm = lines.includes("uwsm");
                const found = lines.filter(l => l.startsWith("term:")).map(l => l.slice(5));
                // ($TERMINAL may be one we don't know: it goes last)
                root.installed = [...new Set(root.order.filter(t => found.includes(t)).concat(found))];
            }
        }
    }

    // Starting things
    function app(argv: var) { Quickshell.execDetached(appCommand(argv)); }

    // A helper in its own systemd scope. wl-copy keeps running in the
    // background to "hold" the copied content: born inside the shell's
    // service, it would die when the shell restarted (systemd kills the whole
    // process group) and the clipboard would be empty (~3ms).
    function scoped(argv: var) {
        Quickshell.execDetached(["systemd-run", "--user", "--scope", "--quiet", "--collect", "--", ...argv]);
    }
    function appCommand(argv: var): var { return hasUwsm ? ["uwsm", "app", "--"].concat(argv) : argv; }

    // A DesktopEntry (the launcher's apps)
    function desktop(entry) {
        if (entry.runInTerminal) terminal(entry.command, false);
        else if (hasUwsm) Quickshell.execDetached(["uwsm", "app", "--", `${entry.id}.desktop`]);
        else entry.execute();
    }

    // hold: waits for Enter after the program ends (to read what it printed)
    function terminal(argv: var, hold: bool) { app(terminalCommand(argv, hold)); }
    function terminalCommand(argv: var, hold: bool): var {
        const name = terminalName;
        const command = hold
            ? ["sh", "-c", `"$@"; printf '\\n%s' "${I18n.t("Enter para fechar")}"; read _`, "sh"].concat(argv)
            : argv;
        return [name].concat(execArgs[name] ?? ["-e"], command);
    }
}
