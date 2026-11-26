pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

// Night light: makes the screen warmer (less blue) through hyprsunset,
// Hyprland's own tool (it changes the color matrix of every monitor).
//
// Modes (settings.mode):
//   "off"   never
//   "on"    always, until turned off
//   "auto"  only inside the schedule (e.g. 18:30 → 06:30, crossing midnight)
//
// hyprsunset runs as a child of the shell while the night light is active and
// is stopped when it isn't (stopping it brings the normal colors back). The
// temperature changes live, through its socket: hyprctl hyprsunset temperature N
//
// Settings live in ~/.local/state/quickshell/by-shell/<id>/nightlight.json.
Singleton {
    id: root

    // ===== Settings (persistent) =====
    readonly property alias settings: adapter

    FileView {
        path: Quickshell.statePath("nightlight.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) writeAdapter();
        }

        JsonAdapter {
            id: adapter
            property string mode: "off"        // "off" | "on" | "auto"
            property int temperature: 4500     // Kelvin: lower = warmer
            property int start: 18 * 60 + 30   // minutes after midnight (18:30)
            property int end: 6 * 60 + 30      // (06:30)
        }
    }

    readonly property int minTemperature: 2500
    readonly property int maxTemperature: 6000   // ~6500 is "no change"

    // ===== Is it on right now? =====
    // Minutes after midnight, refreshed every 20s (enough to hit the schedule).
    property int now: minutesOf(new Date())

    function minutesOf(date): int {
        return date.getHours() * 60 + date.getMinutes();
    }

    Timer {
        interval: 20000
        running: true
        repeat: true
        onTriggered: root.now = root.minutesOf(new Date())
    }

    // The schedule can cross midnight (18:30 → 06:30): then it's "after start OR before end".
    function inSchedule(minutes: int): bool {
        const s = settings.start, e = settings.end;
        return s <= e ? (minutes >= s && minutes < e) : (minutes >= s || minutes < e);
    }

    readonly property bool active: settings.mode === "on"
        || (settings.mode === "auto" && inSchedule(now))

    // ===== hyprsunset =====
    property bool installed: false

    // Checked at startup and again whenever the launcher opens (detect()), so
    // installing hyprsunset later is noticed without restarting the shell.
    Process {
        id: detector
        running: true
        command: ["sh", "-c", "command -v hyprsunset"]
        onExited: code => root.installed = code === 0
    }

    function detect() {
        if (!installed && !detector.running) detector.running = true;
    }

    Process {
        id: sunset
        running: root.active && root.installed
        // The starting temperature; later changes go through the socket (below).
        command: ["hyprsunset", "--temperature", `${root.settings.temperature}`]
    }

    // Slider dragged: send only the last value after a short pause.
    Timer {
        id: applyDelay
        interval: 150
        onTriggered: {
            if (sunset.running)
                Quickshell.execDetached(["hyprctl", "hyprsunset", "temperature", `${root.settings.temperature}`]);
        }
    }

    Connections {
        target: adapter
        function onTemperatureChanged() { applyDelay.restart(); }
    }

    // ===== Actions =====
    function setMode(mode: string) {
        if (["off", "on", "auto"].includes(mode)) settings.mode = mode;
    }

    // Desligada → Ligada → Automática → Desligada
    function cycleMode() {
        const order = ["off", "on", "auto"];
        settings.mode = order[(order.indexOf(settings.mode) + 1) % order.length];
    }

    function setTemperature(kelvin: real) {
        settings.temperature = Math.round(Math.max(minTemperature, Math.min(maxTemperature, kelvin)) / 50) * 50;
    }

    function changeTemperature(step: int) {
        setTemperature(settings.temperature + step * 250);
    }

    // which = "start" | "end"; step in 15-minute units, wrapping around midnight
    function changeTime(which: string, step: int) {
        settings[which] = ((settings[which] + step * 15) % 1440 + 1440) % 1440;
    }

    // 390 → "06:30"
    function formatTime(minutes: int): string {
        const pad = n => String(n).padStart(2, "0");
        return `${pad(Math.floor(minutes / 60))}:${pad(minutes % 60)}`;
    }

    // Text for the UI: "Desligada", "Ligada", "Automática · ativa até 06:30"...
    readonly property string modeName: I18n.t(({ off: "Desligada", on: "Ligada", auto: "Automática" })[settings.mode] ?? "")
    readonly property string status: {
        if (!installed) return I18n.t("hyprsunset não instalado");
        if (settings.mode !== "auto") return modeName;
        return active ? I18n.t("Automática · ativa até %1", formatTime(settings.end))
                      : I18n.t("Automática · começa às %1", formatTime(settings.start));
    }

    // qs ipc call nightlight setMode on|off|auto | toggle | setTemperature 4000 | get
    IpcHandler {
        target: "nightlight"

        function setMode(mode: string): string {
            if (!["off", "on", "auto"].includes(mode)) return `invalid mode "${mode}" (on | off | auto)`;
            root.setMode(mode);
            return "ok";
        }
        // Quick on/off (for a keybind): active → off; otherwise → on
        function toggle(): void { root.setMode(root.active ? "off" : "on"); }
        function setTemperature(kelvin: int): string {
            if (kelvin < root.minTemperature || kelvin > root.maxTemperature)
                return `temperature must be ${root.minTemperature}–${root.maxTemperature} K`;
            root.setTemperature(kelvin);
            return "ok";
        }
        function get(): string {
            return `${root.status} · ${root.settings.temperature}K · ${root.formatTime(root.settings.start)} → ${root.formatTime(root.settings.end)}`;
        }
    }
}
