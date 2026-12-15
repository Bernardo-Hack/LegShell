pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

// Your own themes (Configurações → Aparência → Salvar como tema) to and from
// a file, to take them to another computer or share them:
// legshell-themes.json in your Documents folder (xdg-user-dir DOCUMENTS, e.g.
// ~/Documents or ~/Documentos; ~/Documents if it isn't set). The folder is
// created on the first export if it doesn't exist.
//
//   exportThemes()  writes all of yours there (replacing the file)
//   importThemes()  adds the ones in the file to yours; one with the same name
//                   (upper/lower case ignored) replaces yours
//
// The file:
//   { "legshell": "themes", "version": 1,
//     "themes": [{ "label": "Mine", "radius": 20, "opacity": 0.5, ... }] }
// Import also takes a bare list of themes, or one theme. Missing or wrong
// values become the defaults (Preferences.cleanLook), so a file from an older
// or newer LegShell still loads.
//
// status: the last export/import's result, shown in Settings for a few seconds.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    // Found at startup; "" until then
    property string dir: ""
    readonly property string path: dir ? dir + "/legshell-themes.json" : ""
    readonly property string shownPath: path.startsWith(home + "/") ? "~" + path.slice(home.length) : path

    // (xdg-user-dir answers your home itself when Documents isn't set)
    Process {
        running: true
        command: ["sh", "-c", "xdg-user-dir DOCUMENTS 2>/dev/null || true"]
        stdout: StdioCollector { id: docs }
        onExited: {
            const found = docs.text.trim();
            root.dir = found && found !== root.home ? found : root.home + "/Documents";
        }
    }
    property bool exists: false
    property string status: ""
    onStatusChanged: if (status) clearStatus.restart()

    Timer {
        id: clearStatus
        interval: 6000
        onTriggered: root.status = ""
    }

    FileView {
        id: file
        path: root.path
        blockLoading: true    // import reads text() right after reload()
        printErrors: false    // missing = nothing to import yet
        watchChanges: true
        atomicWrites: true
        onFileChanged: reload()
        onLoaded: root.exists = true
        onLoadFailed: root.exists = false
        onSaved: root.exists = true
        onSaveFailed: root.status = I18n.t("Não deu para gravar %1", root.shownPath)
    }

    // Returns how many were written (0: you have none)
    function exportThemes(): int {
        const list = Preferences.userThemes.map(t => Object.assign({ label: t.label }, Preferences.lookValues(t)));
        if (list.length === 0) {
            status = I18n.t("Você ainda não tem temas salvos");
            return 0;
        }
        if (!dir) return 0;
        // The folder first (a fresh system may not have it yet)
        makeDir.text = JSON.stringify({ legshell: "themes", version: 1, themes: list }, null, 2) + "\n";
        makeDir.running = true;
        status = I18n.t("%1 exportado(s) para %2", list.length, shownPath);
        return list.length;
    }

    Process {
        id: makeDir
        property string text: ""
        command: ["mkdir", "-p", root.dir]
        onExited: file.setText(text)
    }

    // Returns how many were imported, or -1 if the file is missing or broken
    function importThemes(): int {
        file.reload();
        let data;
        try { data = JSON.parse(file.text()); } catch (e) { data = undefined; }
        const list = Array.isArray(data) ? data
            : Array.isArray(data?.themes) ? data.themes
            : typeof data?.label === "string" ? [data] : null;
        if (!list) {
            status = I18n.t("Nenhum tema em %1", shownPath);
            return -1;
        }
        const count = Preferences.addThemes(list);
        status = I18n.t("%1 importado(s) de %2", count, shownPath);
        return count;
    }

    // qs -c legshell ipc call themes exportFile | importFile
    IpcHandler {
        target: "themes"
        function exportFile(): string {
            const n = root.exportThemes();
            return n > 0 ? `exported ${n} to ${root.path}` : "you have no saved themes";
        }
        function importFile(): string {
            const n = root.importThemes();
            return n >= 0 ? `imported ${n} from ${root.path}` : `no themes in ${root.path}`;
        }
    }
}
