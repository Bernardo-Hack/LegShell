import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.launcher
import qs.services

// Quick commands: ">" in "All" runs what follows.
//   >htop          in a terminal (kitty; it stays open after the command ends)
//   >!notify-send oi   without a terminal (in the background)
//   >              alone: the last commands, to run again
//   ⏎ run   ⇧⏎ the other way (terminal ↔ background)   ⌦ forget it from the list
// The last 30 are kept in <state>/commands.json.
Provider {
    id: root

    key: "commands"
    name: I18n.t("Comandos")
    icon: "terminal"
    inTabs: false
    prefix: ">"
    maxInAll: 0   // only with ">" (it's never mixed into a normal search)
    allNeedsQuery: true
    hint: I18n.t("⏎ rodar   ⇧⏎ terminal ↔ fundo   ⌦ esquecer")

    // ===== History =====
    property real written: 0
    FileView {
        path: Quickshell.statePath("commands.json")
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: if (Date.now() - root.written > 1000) reload()
        onAdapterUpdated: {
            root.written = Date.now();
            writeAdapter();
        }
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) writeAdapter();
        }
        JsonAdapter {
            id: history
            property var recent: []   // newest first: ["htop", "!notify-send oi", ...]
        }
    }

    function remember(command: string) {
        history.recent = [command].concat(history.recent.filter(c => c !== command)).slice(0, 30);
    }

    // "!cmd" = in the background; the rest in a terminal
    function background(command: string): bool { return command.startsWith("!"); }
    function bare(command: string): string { return background(command) ? command.slice(1).trim() : command; }

    function itemFor(command: string, typed: bool): var {
        const bg = background(command);
        return {
            key: (typed ? "cmd:typed:" : "cmd:") + command,
            title: bare(command),
            subtitle: (bg ? I18n.t("sem terminal") : I18n.t("no terminal")) + (typed ? "" : "   ·   " + I18n.t("recente")),
            icon: bg ? "zap" : "square-terminal",
            command
        };
    }

    // search() gets what comes after ">"
    function search(text: string): var {
        const typed = text.trim();
        const recent = history.recent
            .filter(c => !typed || (c !== typed && normalize(c).includes(normalize(typed))))
            .map(c => itemFor(c, false));
        return (typed && bare(typed) ? [itemFor(typed, true)] : []).concat(recent);
    }

    // alt (⇧⏎) = the other way: a terminal command in the background, and back
    function activate(item, alt: bool) {
        const bg = background(item.command) !== alt;
        const command = bare(item.command);
        if (!command) return true;
        remember(item.command);
        if (bg) Quickshell.execDetached(["sh", "-c", command]);
        else Quickshell.execDetached(["uwsm", "app", "--", "kitty", "--hold", "sh", "-c", command]);
    }

    function remove(item): bool {
        if (!history.recent.includes(item.command)) return false;
        history.recent = history.recent.filter(c => c !== item.command);
        return true;
    }
}
