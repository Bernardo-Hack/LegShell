import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.launcher
import qs.services

// "Arquivos" section: files and folders in the home folder, by name (fd).
// Hidden ones (~/.config...) and what .gitignore files leave out don't show.
//   ⏎ open with the default app      ⇧⏎ open the folder it's in
// Searching runs fd in the background: search() returns what the last run
// found, and the list refreshes by itself when the next one finishes.
Provider {
    id: root

    key: "files"
    name: I18n.t("Arquivos")
    icon: "folder-search"
    maxInAll: 3
    allNeedsQuery: true
    // No tab: in "All" (the best 3), or up to 50 after "/" ("/relatorio")
    inTabs: false
    prefix: "/"
    hint: I18n.t("⏎ abrir   ⇧⏎ abrir a pasta")
    preview: Component { FilesPreview {} }

    readonly property string home: Quickshell.env("HOME")
    // Fewer letters than this: no search (it would list half the disk)
    readonly property int minLength: 2

    // The query the results are for, and the results: [{ path, name, dir, isDir }]
    property string query: ""
    property var found: []
    // The query waiting for the debounce
    property string next: ""

    function search(text: string): var {
        const q = text.trim();
        // (search() runs inside the launcher's binding: change state later, not now)
        if (q !== next) Qt.callLater(root.request, q);
        if (q.length < minLength || found.length === 0) return [];
        return found.slice(0, 50).map(f => ({
            key: "file:" + f.path,
            title: f.name,
            subtitle: f.dir,
            icon: f.isDir ? "folder" : iconFor(f.name),
            path: f.path,
            isDir: f.isDir
        }));
    }

    function request(q: string) {
        if (q === next) return;
        next = q;
        if (q.length < minLength) {
            fd.running = false;
            query = "";
            found = [];
            return;
        }
        debounce.restart();
    }

    // Typing "relat" → one run, not five
    Timer {
        id: debounce
        interval: 150
        onTriggered: {
            fd.running = false;   // a previous run that hasn't finished: its results are stale
            const words = root.next.split(/\s+/).filter(w => w);
            // "rel 2026" → "rel.*2026" (fd: a regex on the name, case-insensitive)
            fd.pattern = words.map(w => w.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).join(".*");
            fd.forQuery = root.next;
            fd.running = true;
        }
    }

    Process {
        id: fd
        property string pattern: ""
        property string forQuery: ""
        command: ["fd", "--ignore-case", "--absolute-path", "--color", "never",
                  "--max-results", "2000", "--", pattern, root.home]
        stdout: StdioCollector {
            onStreamFinished: {
                if (fd.forQuery !== root.next) return;
                root.found = root.rank(text.split("\n").filter(l => l), fd.forQuery);
                root.query = fd.forQuery;
            }
        }
    }

    // Best first: name starting with what was typed, then the name containing it
    // whole, then the shallowest path; folders before files on a tie
    function rank(lines: var, q: string): var {
        const lower = q.toLowerCase();
        return lines.map(line => {
            const isDir = line.endsWith("/");
            const path = isDir ? line.slice(0, -1) : line;
            const cut = path.lastIndexOf("/");
            const name = path.slice(cut + 1);
            const dir = path.slice(0, cut);
            const n = name.toLowerCase();
            const score = (n.startsWith(lower) ? 0 : n.includes(lower) ? 1 : 2) * 1000
                + path.split("/").length * 10 + (isDir ? 0 : 1);
            return {
                path, name, isDir, score,
                // "/home/b-hck/Documents" → "~/Documents"
                dir: dir.startsWith(root.home) ? "~" + dir.slice(root.home.length) : dir
            };
        }).sort((a, b) => a.score - b.score || a.name.length - b.name.length);
    }

    // Lucide icon from the extension
    function iconFor(name: string): string {
        const ext = name.includes(".") ? name.split(".").pop().toLowerCase() : "";
        const kinds = {
            "file-image": ["png", "jpg", "jpeg", "gif", "webp", "svg", "bmp", "tiff", "avif", "heic", "ico"],
            "file-video": ["mp4", "mkv", "webm", "mov", "avi", "m4v"],
            "file-music": ["mp3", "flac", "ogg", "oga", "opus", "wav", "m4a", "aac"],
            "file-archive": ["zip", "tar", "gz", "xz", "zst", "bz2", "7z", "rar", "iso"],
            "file-spreadsheet": ["xlsx", "xls", "ods", "csv"],
            "file-code": ["js", "ts", "py", "qml", "lua", "sh", "c", "cpp", "h", "rs", "go", "java", "json", "html", "css", "toml", "yaml", "yml"],
            "file-text": ["txt", "md", "pdf", "doc", "docx", "odt", "rtf", "log"]
        };
        for (const icon in kinds) if (kinds[icon].includes(ext)) return icon;
        return "file";
    }

    // A new launcher starts a new search (the files may have changed)
    Connections {
        target: Launcher
        function onOpenChanged() {
            if (Launcher.open) return;
            fd.running = false;
            root.next = "";
            root.query = "";
            root.found = [];
        }
    }

    function activate(item, alt: bool) {
        // ⇧⏎: the folder it's in (a folder: the folder itself)
        const target = alt && !item.isDir ? item.path.slice(0, item.path.lastIndexOf("/")) : item.path;
        Quickshell.execDetached(["uwsm", "app", "--", "xdg-open", target]);
    }
}
