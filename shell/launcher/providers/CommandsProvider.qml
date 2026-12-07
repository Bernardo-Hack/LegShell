import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.launcher
import qs.services

Provider {
    id: root

    key: "commands"
    name: I18n.t("Comandos")
    icon: "terminal"
    inTabs: false
    prefix: ">"
    maxInAll: 0
    allNeedsQuery: true
    hint: I18n.t("⏎ rodar   ⇧⏎ terminal ↔ fundo   ⌦ esquecer")

    JsonStore {
        path: Quickshell.statePath("commands.json")
        JsonAdapter {
            id: history
            property var recent: []
        }
    }

    function remember(command: string) {
        history.recent = [command].concat(history.recent.filter(c => c !== command)).slice(0, 30);
    }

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

    function search(text: string): var {
        const typed = text.trim();
        const recent = history.recent
            .filter(c => !typed || (c !== typed && normalize(c).includes(normalize(typed))))
            .map(c => itemFor(c, false));
        return (typed && bare(typed) ? [itemFor(typed, true)] : []).concat(recent);
    }

    function activate(item, alt: bool) {
        const bg = background(item.command) !== alt;
        const command = bare(item.command);
        if (!command) return true;
        remember(item.command);
        if (bg) Quickshell.execDetached(["sh", "-c", command]);
        else Run.terminal(["sh", "-c", command], true);
    }

    function remove(item): bool {
        if (!history.recent.includes(item.command)) return false;
        history.recent = history.recent.filter(c => c !== item.command);
        return true;
    }
}
