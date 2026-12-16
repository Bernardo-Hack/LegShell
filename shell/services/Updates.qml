pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

// The installed LegShell (Configurações → LegShell): its version, the
// changelog and whether there's an update.
//
// The install is a git clone (~/.local/share/legshell; the shell's folder is a
// link into its shell/). So:
//   version    the newest released "## x.y.z" in CHANGELOG.md, plus the commit
//   changelog  CHANGELOG.md, one entry per "## " heading
//   update     git fetch, then what the remote branch has that we don't
//              (check(): only when asked, e.g. when the page opens: it goes
//              to the network). update() runs update.sh in a terminal: it
//              pulls, runs install.sh again (may ask for sudo) and restarts
//              the shell.
Singleton {
    id: root

    // The repo's folder ("" until known, or if the shell isn't in a git clone)
    property string repo: ""
    property bool isClone: false
    property string commit: ""         // short hash
    property string commitDate: ""     // ISO date of that commit
    property string branch: ""
    property int localChanges: 0       // modified tracked files

    // From CHANGELOG.md
    // [{ title: "Unreleased" | "0.1.0 — 2026-12-08", version: "" | "0.1.0", body: "markdown" }]
    property var changelog: []
    readonly property string version: changelog.find(e => e.version)?.version ?? ""
    // The Unreleased entry has something: newer than the version
    readonly property bool unreleased: changelog.some(e => !e.version && e.body.trim() !== "")

    // ===== The update check =====
    property bool checking: false
    property string error: ""
    property int behind: 0             // commits on the remote we don't have
    property int ahead: 0              // our own commits not on the remote
    property var incoming: []          // their subjects, newest first
    property date checkedAt
    property bool checked: false

    function check() {
        if (!isClone || checker.running) return;
        checking = true;
        error = "";
        checker.running = true;
    }

    // update.sh in a terminal, kept open at the end to read it
    function update() {
        if (isClone) Run.terminal([repo + "/update.sh"], true);
    }

    // ===== Reading =====
    Process {
        id: info
        running: true
        // repo, then: hash \t date \t branch, then the number of changed files
        command: ["sh", "-c", "cd \"$1\" && git rev-parse --show-toplevel && git log -1 --format='%h%x09%cI' && "
            + "git symbolic-ref --short HEAD 2>/dev/null || echo; git status --porcelain --untracked-files=no | wc -l",
            "sh", Quickshell.shellDir]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                if (lines.length < 4 || !lines[0].startsWith("/")) return;
                const [hash, date] = lines[1].split("\t");
                root.repo = lines[0];
                root.commit = hash ?? "";
                root.commitDate = date ?? "";
                root.branch = lines[2].trim();
                root.localChanges = parseInt(lines[3]) || 0;
                root.isClone = true;
            }
        }
    }

    FileView {
        path: root.repo ? root.repo + "/CHANGELOG.md" : ""
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.changelog = root.parseChangelog(text())
    }

    // "## 0.1.0 — 2026-12-08" starts an entry; its "### Added" headings become
    // bold lines (as headings they'd be huge in the launcher)
    function parseChangelog(md: string): var {
        const entries = [];
        for (const line of md.split("\n")) {
            const h = line.match(/^## (.+)$/);
            if (h) {
                entries.push({ title: h[1].trim(), version: h[1].match(/^v?(\d+\.\d+\.\d+)/)?.[1] ?? "", body: "" });
            } else if (entries.length > 0) {
                const sub = line.match(/^#{3,} (.+)$/);
                entries[entries.length - 1].body += (sub ? `**${sub[1]}**` : line) + "\n";
            }
        }
        return entries;
    }

    Process {
        id: checker
        // Fetch (no password prompt; give up after 30 s), then: behind ahead, and the new subjects
        command: ["sh", "-c", "cd \"$1\" && GIT_TERMINAL_PROMPT=0 timeout 30 git fetch --quiet 2>&1 >/dev/null | tail -1 >&2; "
            + "git rev-parse '@{upstream}' >/dev/null 2>&1 || { echo 'no upstream' >&2; exit 1; }; "
            + "git rev-list --left-right --count 'HEAD...@{upstream}'; git log --format=%s 'HEAD..@{upstream}' | head -30",
            "sh", root.repo]
        stdout: StdioCollector { id: checkOut }
        stderr: StdioCollector { id: checkErr }
        onExited: code => {
            const lines = checkOut.text.split("\n").filter(l => l);
            const counts = (lines[0] ?? "").split(/\s+/).map(Number);
            if (code !== 0 || counts.length !== 2) {
                root.error = checkErr.text.trim().split("\n").pop() || I18n.t("git respondeu com erro %1", code);
            } else {
                root.ahead = counts[0];
                root.behind = counts[1];
                root.incoming = lines.slice(1);
                // a fetch that failed still left the old remote state: say so
                root.error = checkErr.text.trim().split("\n").pop() ?? "";
            }
            root.checkedAt = new Date();
            root.checked = true;
            root.checking = false;
        }
    }

    // qs -c legshell ipc call updates check | get
    IpcHandler {
        target: "updates"
        function check(): string {
            root.check();
            return root.isClone ? "checking" : "not a git clone";
        }
        function get(): string {
            return `${root.version || "?"} · ${root.commit} · ${root.branch}`
                + (root.checked ? ` · behind ${root.behind}, ahead ${root.ahead}` : " · not checked")
                + (root.error ? ` · ${root.error}` : "");
        }
    }
}
