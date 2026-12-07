pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

// What happens when you leave the PC alone: lock the session, turn the
// screens off, suspend. The waiting itself is done by hypridle (a small daemon
// of the Hyprland project, a systemd user service): this file only WRITES its
// config (~/.config/hypr/hypridle.conf) from the times in Preferences, and
// restarts it when they change.
//
// hypridle also answers apps that ask "don't sleep now" (a browser playing a
// video, over org.freedesktop.ScreenSaver / systemd inhibitors / Wayland).
// "Manter acordado" (keepAwake) is one of those requests, made by us:
// systemd-inhibit --what=idle while it's on. Not saved: a restart forgets it
// (better than a PC that silently never locks again).
//
// Locking goes through `loginctl lock-session` → hypridle hears it → its
// lock_cmd calls our lock screen (qs -c legshell ipc call lock lock). So other tools
// that lock "the systemd way" work too.
Singleton {
    id: root

    readonly property int lockMinutes: Preferences.idleLock
    readonly property int screenOffMinutes: Preferences.idleScreenOff
    readonly property int suspendMinutes: Preferences.idleSuspend

    // The choices the launcher offers (minutes; 0 = never). IPC accepts any value.
    readonly property var lockOptions: [0, 5, 10, 15, 30, 60]
    readonly property var screenOffOptions: [0, 5, 10, 15, 30, 60]
    readonly property var suspendOptions: [0, 30, 60, 120]

    property bool keepAwake: false

    function set(name: string, minutes: int): bool {
        return Preferences.setIdle(name, minutes);
    }

    // 0 → "Nunca", 90 → "1 h 30 min", 10 → "10 min"
    function label(minutes: int): string {
        if (minutes <= 0) return I18n.t("Nunca");
        const h = Math.floor(minutes / 60), m = minutes % 60;
        if (h === 0) return I18n.t("%1 min", m);
        return m === 0 ? I18n.t("%1 h", h) : I18n.t("%1 h %2 min", h, m);
    }

    // ===== hypridle's config =====
    readonly property string configPath: Quickshell.env("HOME") + "/.config/hypr/hypridle.conf"
    readonly property string dpms: "hyprctl dispatch 'hl.dsp.dpms({action = \"%1\"})'"

    readonly property string config: {
        const listener = (minutes, onTimeout, onResume) => minutes <= 0 ? "" : [
            "",
            "listener {",
            `    timeout = ${minutes * 60}`,
            `    on-timeout = ${onTimeout}`,
            onResume ? `    on-resume = ${onResume}` : "",
            "}"
        ].filter(l => l !== "").join("\n") + "\n";

        return [
            "# Written by Quickshell (services/Idle.qml): hand edits get overwritten.",
            "# Change the times in the launcher (Hardware → Energia) or with",
            "#   qs -c legshell ipc call idle setLock 10 | setScreenOff 15 | setSuspend 0",
            "",
            "general {",
            "    lock_cmd = qs -c legshell ipc call lock lock",
            "    before_sleep_cmd = loginctl lock-session",
            `    after_sleep_cmd = ${dpms.arg("on")}`,
            "    # Suspend waits until the lock screen is up (no desktop flash on wake)",
            "    inhibit_sleep = 3",
            "}",
            ""
        ].join("\n")
            + listener(lockMinutes, "loginctl lock-session", "")
            + listener(screenOffMinutes, dpms.arg("off"), dpms.arg("on"))
            + listener(suspendMinutes, "systemctl suspend", "");
    }

    FileView {
        id: configFile
        path: root.configPath
        blockLoading: true
        printErrors: false   // missing the first time: it's written right away
    }

    // Wait a moment (clicking through the options changes it several times),
    // then write it and restart hypridle — only if something changed.
    onConfigChanged: writeLater.restart()
    Timer {
        id: writeLater
        interval: 800
        running: !Preferences.greeter   // once at startup too
        onTriggered: {
            if (Preferences.greeter || configFile.text() === root.config) return;
            configFile.setText(root.config);
            restart.running = true;
        }
    }
    Process {
        id: restart
        command: ["systemctl", "--user", "restart", "hypridle.service"]
    }

    // "Don't sleep" request held while keepAwake is on (killed when it's off)
    Process {
        running: root.keepAwake && !Preferences.greeter
        command: ["systemd-inhibit", "--what=idle", "--who=Quickshell",
                  "--why=" + I18n.t("Manter acordado"), "--mode=block", "sleep", "infinity"]
    }

    // qs -c legshell ipc call idle setLock 10 | setScreenOff 15 | setSuspend 0 | toggleKeepAwake | get
    // (minutes; 0 = never)
    IpcHandler {
        target: "idle"

        function setLock(minutes: int): string {
            return root.set("lock", minutes) ? "ok" : "minutes must be 0–1440 (0 = never)";
        }
        function setScreenOff(minutes: int): string {
            return root.set("screenOff", minutes) ? "ok" : "minutes must be 0–1440 (0 = never)";
        }
        function setSuspend(minutes: int): string {
            return root.set("suspend", minutes) ? "ok" : "minutes must be 0–1440 (0 = never)";
        }
        function toggleKeepAwake(): void { root.keepAwake = !root.keepAwake; }
        function get(): string {
            const m = n => n > 0 ? n + " min" : "never";
            return `lock: ${m(root.lockMinutes)}, screenOff: ${m(root.screenOffMinutes)}, suspend: ${m(root.suspendMinutes)}, keepAwake: ${root.keepAwake}`;
        }
    }
}
