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
//              (read at the start and again on each check)
//   changelog  CHANGELOG.md, one entry per "## " heading
//   update     git fetch, then what the remote branch has that we don't
//              (check(): when the page opens, and on its own with
//              Preferences.updateCheck: 3 min after the start, then every
//              6 h; a new update is notified once). update() runs update.sh
//              in a terminal: it pulls, runs install.sh again (may ask for
//              sudo) and restarts the shell.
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

    // ===== The update check =====
    property bool checking: false
    property string error: ""
    property int behind: 0             // commits on the remote we don't have
    property int ahead: 0              // our own commits not on the remote
    property string upstream: ""       // the remote branch's commit
    property var incoming: []          // their subjects, newest first
    property date checkedAt
    property bool checked: false

    function check() {
        // the commit and the local changes may have moved since (a commit, a pull)
        refresh();
        if (!isClone || checker.running) return;
        checking = true;
        error = "";
        checker.running = true;
    }

    // ===== On its own =====
    Timer {
        running: root.isClone && Preferences.updateCheck && !Preferences.greeter
        interval: root.checked ? 6 * 3600 * 1000 : 3 * 60 * 1000
        repeat: true
        onTriggered: root.check()
    }

    // Once per remote commit: the notification's button opens the page
    function notifyUpdate() {
        if (!Preferences.updateCheck || behind === 0 || upstream === Preferences.updateNotified) return;
        Preferences.setUpdateNotified(upstream);
        // Already looking at it
        if (Launcher.open && Launcher.currentKey === "settings:about") return;
        notifier.command = ["notify-send", "--app-name", "LegShell", "--icon", "system-software-update",
            "--action", "open=" + I18n.t("Ver"),
            I18n.t("Atualização da LegShell"),
            (behind === 1 ? I18n.t("1 novidade") : I18n.t("%1 novidades", behind))
                + (incoming.length > 0 ? ": " + incoming.slice(0, 3).join(" · ") : "")];
        notifier.running = true;
    }

    Process {
        id: notifier
        // notify-send --action waits, then prints the action clicked
        stdout: StdioCollector {
            onStreamFinished: if (text.trim() === "open") Launcher.showItem("settings", "settings:about")
        }
    }

    // update.sh in a terminal, kept open at the end to read it
    function update() {
        if (isClone) Run.terminal([repo + "/update.sh"], true);
    }

    // ===== Reading =====
    // At the start and on every check()
    function refresh() {
        if (!info.running) info.running = true;
    }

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
                if (!models.running) models.running = true;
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
            + "git rev-list --left-right --count 'HEAD...@{upstream}'; git rev-parse '@{upstream}'; git log --format=%s 'HEAD..@{upstream}' | head -30",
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
                root.upstream = lines[1] ?? "";
                root.incoming = lines.slice(2);
                // a fetch that failed still left the old remote state: say so
                root.error = checkErr.text.trim().split("\n").pop() ?? "";
            }
            root.checkedAt = new Date();
            root.checked = true;
            root.checking = false;
            root.notifyUpdate();
        }
    }

    // ===== Hyprland files kept equal to the models =====
    // hypr/user/*.lua are models: install.sh copies each into
    // ~/.config/hypr/user/ once, and from then on it's yours. The ones listed
    // in ~/.config/legshell/user-sync (one name per line) are replaced by the
    // model on every update.sh / install.sh run instead, yours backed up first.
    // Only the full install has user/ files (--integrate keeps your config).
    readonly property string userSyncFile: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/legshell/user-sync"
    property var userModels: []        // ["animations.lua", …] in the repo
    property var userSync: []          // the ones replaced on update
    property string installMode: ""    // "full" | "integrate" | "" (no install record)

    function userSyncOn(name: string): bool { return userSync.includes(name); }

    function setUserSync(name: string, on: bool) {
        if (!userModels.includes(name)) return;
        // in the models' order; names that aren't models anymore are dropped
        userSync = userModels.filter(n => n === name ? on : userSync.includes(n));
        syncWrite.restart();
    }

    Process {
        id: models
        command: ["sh", "-c", "cd \"$1/hypr/user\" && ls -1 -- *.lua", "sh", root.repo]
        stdout: StdioCollector {
            onStreamFinished: root.userModels = text.split("\n").filter(n => /^[A-Za-z0-9_.-]+\.lua$/.test(n))
        }
    }

    // Same rules as install.sh's user_sync_list: "#" comments, blanks ignored
    FileView {
        path: root.userSyncFile
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.userSync = text().split("\n").map(l => l.replace(/#.*/, "").replace(/\s/g, ""))
                                       .filter(n => /^[A-Za-z0-9_.-]+\.lua$/.test(n))
        onLoadFailed: root.userSync = []
    }

    // Written a moment after the last change (switches flipped in a row make one
    // write); mkdir: ~/.config/legshell may not exist yet
    Timer {
        id: syncWrite
        interval: 300
        onTriggered: {
            syncWriter.command = ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"", "sh", root.userSyncFile,
                "# user/ files that install.sh / update.sh replace with LegShell's models (Settings → LegShell)\n"
                + root.userSync.map(n => n + "\n").join("")];
            syncWriter.running = true;
        }
    }
    Process { id: syncWriter }

    // The install record: MODE='full' or 'integrate'
    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/legshell/install.env"
        printErrors: false
        onLoaded: root.installMode = text().match(/^MODE='(\w+)'/m)?.[1] ?? ""
        onLoadFailed: root.installMode = ""
    }

    // qs -c legshell ipc call updates check | get | setAuto false
    // qs -c legshell ipc call updates userFiles                  → the user/ files, synced or yours
    // qs -c legshell ipc call updates setUserSync inputs true    → replaced by the model on update
    IpcHandler {
        target: "updates"
        // Starts the check and returns at once (git fetch can take up to 30 s):
        // `updates get` a moment later shows the result
        function check(): string {
            if (!root.isClone) return "not a git clone";
            root.check();
            return "checking… (updates get shows the result)";
        }
        function setAuto(on: bool): string {
            Preferences.setUpdateCheck(on);
            return on ? "checks on its own" : "checks only when asked";
        }
        function get(): string {
            const state = root.checking ? "checking…"
                : !root.checked ? "not checked yet"
                : (root.behind > 0 ? `update available: ${root.behind} new commit(s)` : "up to date")
                    + (root.ahead > 0 ? `, ${root.ahead} of your own not pushed` : "")
                    + ` (checked at ${Qt.formatDateTime(root.checkedAt, "hh:mm")})`;
            return `LegShell ${root.version || "?"} · ${root.commit} · ${root.branch} · ${state}`
                + (root.error ? ` · ${root.error}` : "")
                + (Preferences.updateCheck ? " · checks on its own" : " · checks only when asked");
        }
        function userFiles(): string {
            if (root.userModels.length === 0) return "no hypr/user models found (not a git clone?)";
            return root.userModels.map(n => `${root.userSyncOn(n) ? "synced" : "yours "}  ${n}`).join("\n")
                + (root.installMode === "integrate" ? "\n(--integrate install: there are no user/ files to sync)" : "");
        }
        function setUserSync(file: string, on: bool): string {
            const name = file.endsWith(".lua") ? file : file + ".lua";
            if (!root.userModels.includes(name)) return `no model "${name}": ${root.userModels.join(", ")}`;
            root.setUserSync(name, on);
            return on ? `${name}: replaced by the model on every update (yours backed up)` : `${name}: yours, never replaced`;
        }
    }
}
