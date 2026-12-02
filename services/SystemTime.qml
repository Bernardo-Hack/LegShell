pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// The computer's clock settings (systemd-timedated, through timedatectl), for
// the launcher's Configurações → Idioma e hora page: time zone, automatic time
// (NTP) and whether the motherboard clock (RTC) keeps local time or UTC.
//
// Changing any of them asks for the admin password (polkit: the shell's own
// dialog, PolkitDialog); for a few minutes after that, it doesn't ask again.
//
//   SystemTime.refresh()                         read the current settings
//   SystemTime.setTimezone("America/Sao_Paulo")
//   SystemTime.setNtp(true)  /  SystemTime.setLocalRtc(false)
//   SystemTime.setTime("2026-12-02 14:30:00")   (automatic time off)
Singleton {
    id: root

    // The settings below were read at least once (before that they're defaults)
    property bool loaded: false
    property string timezone: ""
    property bool ntp: false          // set the time from the internet
    property bool canNtp: true        // a time sync service is installed
    property bool synced: false       // ...and it has synced
    property bool localRtc: false     // the motherboard clock keeps local time (Windows does)
    // The last change that failed (wrong password, cancelled...): "" = none
    property string error: ""
    readonly property bool busy: change.running

    // Time zones by region: { "America": ["America/Sao_Paulo", ...], ..., "UTC": ["UTC"] }
    // (only the "Region/City" ones and UTC: not the old aliases like "Brazil/East")
    property var zones: ({})
    readonly property var regions: ["Africa", "America", "Antarctica", "Arctic", "Asia", "Atlantic",
                                    "Australia", "Europe", "Indian", "Pacific", "UTC"]

    function regionOf(zone: string): string {
        return zone.includes("/") ? zone.split("/")[0] : "UTC";
    }

    function refresh() { show.running = true; }
    function loadZones() {
        if (Object.keys(zones).length === 0) list.running = true;
    }

    function setTimezone(zone: string) {
        if (zone && zone !== timezone) run(["timedatectl", "set-timezone", zone]);
    }
    function setNtp(on: bool) {
        if (on !== ntp) run(["timedatectl", "set-ntp", on ? "true" : "false"]);
    }
    // "2026-12-02 14:30:00" (only with automatic time off: timedated refuses it otherwise)
    function setTime(when: string) {
        run(["timedatectl", "set-time", when]);
    }
    function setLocalRtc(on: bool) {
        if (on !== localRtc) run(["timedatectl", "set-local-rtc", on ? "1" : "0"]);
    }

    function run(command) {
        if (change.running) return;
        error = "";
        change.command = command;
        change.running = true;
    }

    // "Timezone=America/Sao_Paulo\nNTP=yes\n..."
    Process {
        id: show
        command: ["timedatectl", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                const values = {};
                for (const line of text.split("\n")) {
                    const i = line.indexOf("=");
                    if (i > 0) values[line.slice(0, i)] = line.slice(i + 1);
                }
                root.timezone = values.Timezone ?? "";
                root.ntp = values.NTP === "yes";
                root.canNtp = values.CanNTP !== "no";
                root.synced = values.NTPSynchronized === "yes";
                root.localRtc = values.LocalRTC === "yes";
                root.loaded = true;
            }
        }
    }

    Process {
        id: list
        command: ["timedatectl", "list-timezones"]
        stdout: StdioCollector {
            onStreamFinished: {
                const byRegion = {};
                for (const zone of text.split("\n")) {
                    const region = root.regionOf(zone);
                    if (!zone || !root.regions.includes(region)) continue;
                    if (region === "UTC" && zone !== "UTC") continue;
                    (byRegion[region] = byRegion[region] ?? []).push(zone);
                }
                root.zones = byRegion;
            }
        }
    }

    Process {
        id: change
        stderr: StdioCollector { id: changeErr }
        onExited: code => {
            // timedatectl prints a warning on set-local-rtc 1 even when it works
            root.error = code !== 0 ? (changeErr.text.trim().split("\n").pop() || "error " + code) : "";
            root.refresh();
        }
    }

    Component.onCompleted: refresh()
}
