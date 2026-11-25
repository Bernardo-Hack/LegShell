pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Histórico do clipboard, guardado pelo cliphist (~/.cache/cliphist/db).
//
// Quem GRAVA o histórico é o cliphist.service (systemd, fora da shell):
//   wl-paste --watch cliphist store
// Assim o histórico continua sendo gravado mesmo com a shell parada/reiniciando.
// (systemctl --user enable --now cliphist.service)
//
// Aqui a gente só LÊ e age sobre ele:
//   cliphist list     → lista o histórico (mais novo primeiro)
//   cliphist decode N → devolve o conteúdo completo do item N
//
// A lista é relida quando o launcher abre (services/Launcher.qml), que é
// quando ela aparece na tela.
Singleton {
    id: root

    // [{ id: "12", text: "prévia (até 100 chars)", isImage: false, info: "" }]
    property var entries: []

    // ===== Lista =====
    // Várias mudanças seguidas → uma leitura só (espera 150ms de "silêncio").
    Timer {
        id: refreshDelay
        interval: 150
        onTriggered: root.refresh()
    }

    function refresh() {
        if (!lister.running) lister.running = true;
    }

    Process {
        id: lister
        running: true
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.entries = text.split("\n").filter(l => l.includes("\t")).map(line => {
                    const tab = line.indexOf("\t");
                    const preview = line.slice(tab + 1);
                    // Imagens aparecem como "[[ binary data 1.2 MiB png 1920x1080 ]]"
                    const img = preview.match(/^\[\[ binary data (.*) \]\]$/);
                    return {
                        id: line.slice(0, tab),
                        text: img ? "" : preview,
                        isImage: img !== null,
                        info: img ? img[1] : ""
                    };
                });
            }
        }
    }

    // ===== Ações =====
    // O id vem do próprio cliphist, mas conferimos que é só número antes de
    // colocar num comando de shell.
    function valid(id: string): bool {
        return /^\d+$/.test(id);
    }

    // O wl-copy fica rodando em segundo plano pra "segurar" o conteúdo copiado.
    // Se ele nascesse dentro do serviço da shell, morreria quando a shell
    // reiniciasse (o systemd mata o grupo de processos inteiro) e o clipboard
    // ficaria vazio. "systemd-run --scope" cria um grupo próprio pra ele (~3ms).
    readonly property var ownScope: ["systemd-run", "--user", "--scope", "--quiet", "--collect", "--"]

    function copy(id: string) {
        if (!valid(id)) return;
        Quickshell.execDetached([...ownScope, "sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", id]);
    }

    // Copia e manda Ctrl+V pra janela que estava com foco (Ctrl+Shift+V em terminais).
    // O sleep dá tempo do launcher fechar e o foco voltar pra janela.
    function paste(id: string) {
        if (!valid(id)) return;
        const lua = `
            local w = hl.get_active_window()
            local c = string.lower(w and w.class or "")
            local terms = { "kitty", "alacritty", "foot", "wezterm", "ghostty", "konsole", "terminal" }
            local isTerm = false
            for _, t in ipairs(terms) do if string.find(c, t, 1, true) then isTerm = true end end
            hl.dispatch(hl.dsp.send_shortcut({ mods = isTerm and "CTRL SHIFT" or "CTRL", key = "V" }))`;
        Quickshell.execDetached([...ownScope, "sh", "-c", 'cliphist decode "$1" | wl-copy && sleep 0.3 && hyprctl eval "$2"', "sh", id, lua]);
    }

    function remove(id: string) {
        if (!valid(id)) return;
        // "cliphist delete" lê linhas no formato do "list" (id<TAB>prévia)
        Quickshell.execDetached(["sh", "-c", 'printf "%s\\t\\n" "$1" | cliphist delete', "sh", id]);
        entries = entries.filter(e => e.id !== id); // some da tela na hora
        refreshDelay.restart();
    }

    function clear() {
        Quickshell.execDetached(["cliphist", "wipe"]);
        entries = [];
    }
}
